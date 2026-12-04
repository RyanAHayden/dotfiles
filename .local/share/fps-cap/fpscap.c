// Live per-game frame cap as a Vulkan layer, replacing MangoHud's limiter: changing MangoHud's cap means a
// config reload, which hung Fortnite (MangoHud 0.8.4, vkd3d). Reads ~/.local/state/fps-cap/<game>, else
// .../default (a number, 0 or missing = uncapped), re-read every 250 ms. <game> = wine-<Exe> for Proton,
// else the exe basename; bin/fps-cap.sh writes these files. Enabled with MANGOHUD=1 (fps_cap.json).
// Waits after present (low latency) with a short spin at the end (precise pacing).
// Build: cc -O2 -shared -fPIC -o libfpscap.so fpscap.c   (needs vulkan-headers)
// 32-bit games (BO2/Plutonium, fps_cap_x86.json): cc -m32 -O2 -shared -fPIC -o libfpscap32.so fpscap.c
// ponytail: one global instance/device table, no teardown; fine for one game per process
#include <vulkan/vk_layer.h>
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <time.h>
#include <unistd.h>

#define EXPORT __attribute__((visibility("default")))
#define MAXDEV 8

static PFN_vkGetInstanceProcAddr next_gipa;
static struct { void *key; PFN_vkGetDeviceProcAddr gdpa; PFN_vkQueuePresentKHR present; } devs[MAXDEV];
static char game_path[512], default_path[512];
static long long interval_ns, next_check, deadline;

static void *key_of(const void *h) { return *(void **)h; } // loader dispatch table pointer, shared by device and its queues

static long long now_ns(void) {
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1000000000LL + t.tv_nsec;
}

static void init_paths(void) {
	char cmd[4096] = "", name[256] = "";
	FILE *f = fopen("/proc/self/cmdline", "r");
	size_t n = f ? fread(cmd, 1, sizeof cmd - 1, f) : 0;
	if (f) fclose(f);
	for (size_t i = 0; i < n; i += strlen(cmd + i) + 1) { // first arg ending in .exe -> wine-<base>
		char *a = cmd + i, *s = a + strlen(a);
		if (s - a > 4 && !strcasecmp(s - 4, ".exe")) {
			char *b = a;
			for (char *p = a; *p; p++) if (*p == '/' || *p == '\\') b = p + 1;
			snprintf(name, sizeof name, "wine-%.*s", (int)(s - 4 - b), b);
			break;
		}
	}
	if (!*name) { // native: exe basename
		char exe[512];
		ssize_t l = readlink("/proc/self/exe", exe, sizeof exe - 1);
		if (l > 0) { exe[l] = 0; char *b = strrchr(exe, '/'); snprintf(name, sizeof name, "%s", b ? b + 1 : exe); }
	}
	const char *st = getenv("XDG_STATE_HOME"), *home = getenv("HOME");
	char dir[400];
	if (st && *st) snprintf(dir, sizeof dir, "%s/fps-cap", st);
	else snprintf(dir, sizeof dir, "%s/.local/state/fps-cap", home ? home : "");
	snprintf(game_path, sizeof game_path, "%s/%s", dir, name);
	snprintf(default_path, sizeof default_path, "%s/default", dir);
}

static long read_cap(const char *path) {
	FILE *f = fopen(path, "r");
	if (!f) return -1;
	long v = -1;
	if (fscanf(f, "%ld", &v) != 1) v = -1;
	fclose(f);
	return v;
}

static VkResult VKAPI_CALL QueuePresentKHR(VkQueue q, const VkPresentInfoKHR *info) {
	long long t = now_ns();
	static int log_on = -1, frames;
	if (log_on < 0) log_on = getenv("FPS_CAP_LOG") != NULL; // FPS_CAP_LOG=1: presents per 250 ms window, x4 = fps
	frames++;
	if (t >= next_check) {
		if (log_on) fprintf(stderr, "fps_cap: %d fps (cap file %s)\n", frames * 4, game_path);
		frames = 0;
		next_check = t + 250000000LL;
		long cap = read_cap(game_path);
		if (cap < 0) cap = read_cap(default_path);
		interval_ns = cap > 0 ? 1000000000LL / cap : 0;
	}
	// Present first, wait after: the frame goes out as soon as it is drawn, and the wait lands before the
	// game's next input read (MangoHud calls this "late"). Waiting before present held finished frames back.
	VkResult r = VK_ERROR_DEVICE_LOST;
	void *k = key_of(q);
	for (int i = 0; i < MAXDEV; i++)
		if (devs[i].key == k) { r = devs[i].present(q, info); break; }
	if (interval_ns) {
		t = now_ns();
		if (deadline > t) {
			// Sleep to ~200 us short, then spin: clock_nanosleep alone wakes 50-100 us late, which is jitter.
			long long wake = deadline - 200000;
			if (wake > t) {
				struct timespec ts = { wake / 1000000000LL, wake % 1000000000LL };
				clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &ts, NULL);
			}
			while (now_ns() < deadline) {}
			deadline += interval_ns;
		} else {
			deadline = t + interval_ns; // late or just enabled: no catch-up burst
		}
	}
	return r;
}

static VkResult VKAPI_CALL CreateInstance(const VkInstanceCreateInfo *ci, const VkAllocationCallbacks *a, VkInstance *inst) {
	VkLayerInstanceCreateInfo *l = (VkLayerInstanceCreateInfo *)ci->pNext;
	while (l && !(l->sType == VK_STRUCTURE_TYPE_LOADER_INSTANCE_CREATE_INFO && l->function == VK_LAYER_LINK_INFO))
		l = (VkLayerInstanceCreateInfo *)l->pNext;
	if (!l) return VK_ERROR_INITIALIZATION_FAILED;
	next_gipa = l->u.pLayerInfo->pfnNextGetInstanceProcAddr;
	l->u.pLayerInfo = l->u.pLayerInfo->pNext;
	PFN_vkCreateInstance create = (PFN_vkCreateInstance)next_gipa(NULL, "vkCreateInstance");
	if (!*game_path) init_paths();
	return create(ci, a, inst);
}

static VkResult VKAPI_CALL CreateDevice(VkPhysicalDevice pd, const VkDeviceCreateInfo *ci, const VkAllocationCallbacks *a, VkDevice *dev) {
	VkLayerDeviceCreateInfo *l = (VkLayerDeviceCreateInfo *)ci->pNext;
	while (l && !(l->sType == VK_STRUCTURE_TYPE_LOADER_DEVICE_CREATE_INFO && l->function == VK_LAYER_LINK_INFO))
		l = (VkLayerDeviceCreateInfo *)l->pNext;
	if (!l) return VK_ERROR_INITIALIZATION_FAILED;
	PFN_vkGetInstanceProcAddr gipa = l->u.pLayerInfo->pfnNextGetInstanceProcAddr;
	PFN_vkGetDeviceProcAddr gdpa = l->u.pLayerInfo->pfnNextGetDeviceProcAddr;
	l->u.pLayerInfo = l->u.pLayerInfo->pNext;
	PFN_vkCreateDevice create = (PFN_vkCreateDevice)gipa(NULL, "vkCreateDevice");
	VkResult r = create(pd, ci, a, dev);
	if (r != VK_SUCCESS) return r;
	void *k = key_of(*dev);
	for (int i = 0; i < MAXDEV; i++)
		if (!devs[i].key || devs[i].key == k) {
			devs[i].gdpa = gdpa;
			devs[i].present = (PFN_vkQueuePresentKHR)gdpa(*dev, "vkQueuePresentKHR");
			devs[i].key = k;
			break;
		}
	return r;
}

static PFN_vkVoidFunction VKAPI_CALL GetDeviceProcAddr(VkDevice dev, const char *name) {
	if (!strcmp(name, "vkGetDeviceProcAddr")) return (PFN_vkVoidFunction)GetDeviceProcAddr;
	void *k = key_of(dev);
	for (int i = 0; i < MAXDEV; i++)
		if (devs[i].key == k) {
			if (!strcmp(name, "vkQueuePresentKHR"))
				return devs[i].present ? (PFN_vkVoidFunction)QueuePresentKHR : NULL;
			return devs[i].gdpa(dev, name);
		}
	return NULL;
}

static PFN_vkVoidFunction VKAPI_CALL GetInstanceProcAddr(VkInstance inst, const char *name) {
	if (!strcmp(name, "vkGetInstanceProcAddr")) return (PFN_vkVoidFunction)GetInstanceProcAddr;
	if (!strcmp(name, "vkCreateInstance")) return (PFN_vkVoidFunction)CreateInstance;
	if (!strcmp(name, "vkCreateDevice")) return (PFN_vkVoidFunction)CreateDevice;
	if (!strcmp(name, "vkGetDeviceProcAddr")) return (PFN_vkVoidFunction)GetDeviceProcAddr;
	return next_gipa ? next_gipa(inst, name) : NULL;
}

EXPORT VkResult VKAPI_CALL fpscap_NegotiateLoaderLayerInterfaceVersion(VkNegotiateLayerInterface *v) {
	if (v->loaderLayerInterfaceVersion > 2) v->loaderLayerInterfaceVersion = 2;
	v->pfnGetInstanceProcAddr = GetInstanceProcAddr;
	v->pfnGetDeviceProcAddr = GetDeviceProcAddr;
	v->pfnGetPhysicalDeviceProcAddr = NULL;
	return VK_SUCCESS;
}
