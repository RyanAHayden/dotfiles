import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.Commons
import qs.Ui

// Crossed-out earbuds while no paired headphones are connected; left click connects them (in BlueZ's order, first
// one in range wins). Hidden once they're connected, where superwhisper.pods takes over the slot.
BarWidget {
  id: root
  moduleName: "ryha.airpods-connect"

  readonly property var phones: (Bluetooth.devices ? Bluetooth.devices.values : [])
    .filter(d => d.paired && /^audio-head(phones|set)$/.test(d.icon))
  readonly property bool anyConnected: phones.some(d => d.connected)
  readonly property string names: phones.map(d => d.name).join(", ")
  property bool connecting: false

  visible: phones.length > 0 && !anyConnected
  implicitWidth: visible ? button.implicitWidth : 0
  implicitHeight: button.implicitHeight
  onAnyConnectedChanged: if (anyConnected) connecting = false

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Timer { id: giveUp; interval: 20000; onTriggered: root.connecting = false }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󱡐"
    opacity: root.connecting ? 0.5 : 1
    tooltipText: (root.connecting ? strings.t("connecting") : strings.t("tooltip")).arg(root.names)
    onPressed: function (mouseButton) {
      if (mouseButton !== Qt.LeftButton || root.connecting) return
      root.connecting = true
      giveUp.restart()
      // addresses go in as arguments, never into the script text
      Quickshell.execDetached(["sh", "-c", 'for a; do omarchy-bluetooth connect "$a" && exit; done', "sh"]
        .concat(root.phones.map(d => d.address)))
    }
  }
}
