#!/usr/bin/env bash
# ~/.nixcfg/scripts/restore-check.sh
# Read-only check of the files nixcfg relies on but can't rebuild, because
# they live outside the repo: the SSH keys named in ~/.ssh/config
# (modules/ssh.nix), the ~/.voice clone, unpushed work in ~/.nixcfg, and this
# machine's backup (restic on the x1, Time Machine on the Mac). Run it after
# a fresh install, and now and then to make sure a restore would work.
#
# Usage: scripts/restore-check.sh   (fish: restorecheck)
# Prints OK / WARN / MISSING per item; exits 1 if anything is MISSING.
# Never prints a key or password. Works with macOS's bash 3.2. Changes nothing.
set -u

missing=0
ok()   { printf '  OK       %s\n' "$*"; }
warn() { printf '  WARN     %s\n' "$*"; }
miss() { printf '  MISSING  %s\n' "$*"; missing=1; }
tilde() { echo "${1/#$HOME/\~}"; }

echo "== SSH keys named in ~/.ssh/config"
if [ -f "$HOME/.ssh/config" ]; then
  while read -r key; do
    if [ ! -f "$key" ]; then
      miss "$(tilde "$key")"
    elif [ -n "$(find "$key" \( -perm -004 -o -perm -040 \) 2>/dev/null)" ]; then
      warn "$(tilde "$key") is readable by others (chmod 600 it)"
    else
      ok "$(tilde "$key")"
    fi
  done < <(grep -iE '^[[:space:]]*IdentityFile[[:space:]]' "$HOME/.ssh/config" \
             | awk '{print $2}' | sed "s|^~|$HOME|" | sort -u)
else
  miss "~/.ssh/config (switch first: Home Manager writes it from modules/ssh.nix)"
fi
if [ -f "$HOME/.ssh/config.local" ]; then ok "~/.ssh/config.local (per-machine hosts)"; fi

echo "== Repositories"
repo() {
  local dir=$1 name; name=$(tilde "$dir")
  if [ ! -d "$dir/.git" ]; then miss "$name is not cloned"; return; fi
  local dirty ahead
  dirty=$(git -C "$dir" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  ahead=$(git -C "$dir" rev-list --count '@{u}..HEAD' 2>/dev/null || echo '?')
  if [ "$dirty" != 0 ] || [ "$ahead" != 0 ]; then
    warn "$name: $dirty uncommitted, $ahead unpushed (only this machine has them)"
  else
    ok "$name: clean and pushed"
  fi
}
repo "$HOME/.nixcfg"
repo "$HOME/.voice"

echo "== Gitea (needs the home network or the VPN)"
if out=$(ssh -o BatchMode=yes -o ConnectTimeout=5 -T gitea 2>&1 </dev/null); [[ "$out" == *"successfully authenticated"* ]]; then
  ok "ssh gitea: key accepted"
else
  warn "ssh gitea: not reachable or key refused"
fi

echo "== Backup"
if [ "$(uname -s)" = Darwin ]; then
  if tmutil destinationinfo 2>/dev/null | grep -q '^Name'; then
    ok "Time Machine destination: $(tmutil destinationinfo | awk -F': ' '/^Name/{print $2; exit}')"
    latest=$(tmutil latestbackup 2>/dev/null | tail -1)
    if [ -n "$latest" ]; then ok "latest backup: $(basename "$latest")"; else warn "no Time Machine backup reachable right now"; fi
  else
    miss "Time Machine has no destination (System Settings > General > Time Machine)"
  fi
else
  if systemctl is-active --quiet restic-backups-x1.timer 2>/dev/null; then
    ok "restic-backups-x1.timer is active"
    last=$(systemctl show -p ExecMainExitTimestamp --value restic-backups-x1.service 2>/dev/null)
    result=$(systemctl show -p Result --value restic-backups-x1.service 2>/dev/null)
    if [ -z "$last" ]; then warn "restic has not run since boot (sudo systemctl start restic-backups-x1)"
    elif [ "$result" = success ]; then ok "last run: $last"
    else warn "last run failed: $last (systemctl status restic-backups-x1)"; fi
  else
    miss "restic-backups-x1.timer is not active (modules/nixos/backup.nix)"
  fi
  if sudo -n test -s /etc/restic/password 2>/dev/null; then ok "/etc/restic/password"
  elif sudo -n true 2>/dev/null; then miss "/etc/restic/password (restore it from Bitwarden)"
  else warn "/etc/restic/password: can't check without sudo"; fi
fi

echo "== Keep in Bitwarden (can't be checked from here)"
echo "  - the SSH keys above (at least infra_gitea, which unlocks everything else)"
echo "  - the WireGuard tunnel config"
[ "$(uname -s)" = Darwin ] || echo "  - the restic password (/etc/restic/password)"

exit "$missing"
