# ~/.nixcfg/modules/nixos/backup.nix
# Daily encrypted restic backup of the x1 files nixcfg can't rebuild: SSH
# and GPG keys, sign-ins, the GNOME keyring, the WireGuard tunnel and your own
# files. The repository is on the Synology (/mnt/backups/x1/restic, an NFS
# automount from nfs.nix). It runs as root, so it can read
# /etc/NetworkManager as well as your home folder.
#
# The password is in /etc/restic/password, outside this repo (and with a
# copy in Bitwarden: without it the backup can't be read). Create it before
# the first switch; README.md has the steps.
#
# Away from home without the VPN the Synology can't be reached: that day's
# run fails after 20 seconds (systemctl status restic-backups-x1 shows it)
# and the next daily run tries again.
#
# `sudo restic-x1 snapshots` lists backups; `sudo restic-x1 restore latest
# --target /tmp/restore --include /home/paul/.ssh` gets files back.
{ config, pkgs, lib, ... }:

let
  home = "/home/paul";

  # Backed up when they exist; a missing one (fresh install) is skipped
  # instead of failing the run.
  paths = [
    "${home}/.ssh"
    "${home}/.gnupg"
    "${home}/.config/gh"
    "${home}/.terraform.d"
    "${home}/.local/share/keyrings"
    "${home}/Documents"
    "${home}/src"
    "/etc/NetworkManager/system-connections"
  ];
in
{
  services.restic.backups.x1 = {
    repository = "/mnt/backups/x1/restic";
    passwordFile = "/etc/restic/password";
    initialize = true;   # creates the repository on the first run

    dynamicFilesFrom = ''
      for p in ${lib.escapeShellArgs paths}; do
        [ -e "$p" ] && echo "$p"
      done
      exit 0
    '';

    exclude = [
      "node_modules"
      ".direnv"
      "result"
      "result-*"
      "@eaDir"
    ];

    # Fail fast when the Synology is unreachable, instead of hanging on NFS
    backupPrepareCommand = ''
      #!${pkgs.runtimeShell}
      ${pkgs.coreutils}/bin/timeout 20 ${pkgs.coreutils}/bin/stat -t /mnt/backups/x1 > /dev/null || {
        echo "Synology not reachable (home network or VPN needed); skipping this run" >&2
        exit 1
      }
    '';

    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;          # catch up after the laptop was off or asleep
      RandomizedDelaySec = "1h";
    };

    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 5"
      "--keep-monthly 12"
    ];
  };
}
