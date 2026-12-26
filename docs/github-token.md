# GitHub token that doesn't expire

`gh` logins get revoked by a password reset, a security sweep, or a year unused. A classic token set to never
expire lasts until you revoke it by hand. Make one per account (RyanAHayden, FIZL0).

1. Signed in as that account, open https://github.com/settings/tokens/new (Tokens (classic)).
2. Note: the machine's name. **Expiration: No expiration.** Scopes: `repo`, `workflow`, `read:org`
   (add `admin:public_key` to manage SSH keys with `gh`).
3. Generate it and copy it. GitHub only shows it once.
4. Load it into `gh` without it landing in shell history. The prompt reads one line, so paste and press Enter:
   ```
   read -rs t && echo "$t" | gh auth login -h github.com --with-token && unset t
   gh auth setup-git
   gh auth status
   ```
5. With two accounts, the last login becomes active; switch with `gh auth switch -u <user>`.

If a token leaks, revoke it at https://github.com/settings/tokens and make a new one.
