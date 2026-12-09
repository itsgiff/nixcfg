#!/usr/bin/env bash
set -euo pipefail

# nixinit.sh - Bootstrap script for NixOS configuration
# Usage: wget -O- https://raw.githubusercontent.com/itsgiff/nixcfg/main/scripts/nixinit.sh | bash
# or: curl -L https://raw.githubusercontent.com/itsgiff/nixcfg/main/scripts/nixinit.sh | bash

echo "=== NixOS Configuration Bootstrap ==="
echo "This script will set up your NixOS configuration using the nixcfg repository."

# Check if running as root and exit if so
if [ "$(id -u)" -eq 0 ]; then
  echo "ERROR: This script should not be run as root. Please run as a regular user." >&2
  exit 1
fi

# Function to prompt for hostname - strict validation for only x1 or macbook
prompt_hostname() {
  # Read from the terminal, not stdin: under `curl ... | bash`, stdin is the script itself
  read -r -p "Enter hostname for this machine (x1 or macbook): " hostname < /dev/tty
  
  # Validate hostname is one of the expected values
  if [[ "$hostname" != "x1" && "$hostname" != "macbook" ]]; then
    # stderr, so the message is shown instead of being captured by $(prompt_hostname)
    echo "ERROR: Hostname must be one of: x1 or macbook." >&2
    echo "The flake configuration is only set up for these specific hosts." >&2
    echo "Aborting." >&2
    exit 1
  fi
  
  echo "$hostname"
}

# Backup original configuration files
backup_configs() {
  echo "Backing up original configuration files..."
  if [[ -f /etc/nixos/configuration.nix ]]; then
    sudo cp /etc/nixos/configuration.nix /etc/nixos/configuration.nix.backup
    echo "Backup created at /etc/nixos/configuration.nix.backup"
  fi
  
  if [[ -f /etc/nixos/hardware-configuration.nix ]]; then
    sudo cp /etc/nixos/hardware-configuration.nix /etc/nixos/hardware-configuration.nix.backup
    echo "Backup created at /etc/nixos/hardware-configuration.nix.backup"
  fi
}

# Update hostname in configuration
update_hostname() {
  local hostname=$1
  if [[ -f /etc/nixos/configuration.nix ]]; then
    echo "Setting hostname to: $hostname"
    # Try to update existing hostname setting
    if grep -q "networking.hostname" /etc/nixos/configuration.nix; then
      sudo sed -i "s/networking.hostname = \".*\";/networking.hostname = \"$hostname\";/" /etc/nixos/configuration.nix
    else
      # If hostname isn't set, add it after the imports section
      sudo sed -i "/^}/i \ \ networking.hostname = \"$hostname\";" /etc/nixos/configuration.nix
    fi
  else
    echo "No configuration.nix found. Skipping hostname update."
  fi
}

# Add git to configuration if not present
add_git() {
  if [[ -f /etc/nixos/configuration.nix ]]; then
    echo "Adding git to configuration if not already present..."
    if grep -q "environment.systemPackages" /etc/nixos/configuration.nix; then
      if ! grep -q "git" /etc/nixos/configuration.nix; then
        sudo sed -i "/environment.systemPackages = with pkgs; \[/a \ \ \ \ git" /etc/nixos/configuration.nix
      fi
    else
      # If systemPackages isn't defined, add it before the closing brace
      sudo sed -i "/^}/i \ \ environment.systemPackages = with pkgs; [\n\ \ \ \ git\n\ \ ];" /etc/nixos/configuration.nix
    fi
  else
    echo "No configuration.nix found. Skipping git addition."
  fi
}

# Apply configuration
apply_config() {
  echo "Applying configuration changes..."
  if [[ -f /etc/nixos/configuration.nix ]]; then
    sudo nixos-rebuild switch
  else
    echo "No configuration.nix found. Skipping initial rebuild."
  fi
}

# Clone nixcfg repository
clone_repo() {
  echo "Cloning nixcfg repository..."
  if [ -d "$HOME/.nixcfg" ]; then
    echo "~/.nixcfg directory already exists. Backing it up..."
    mv "$HOME/.nixcfg" "$HOME/.nixcfg.bak.$(date +%Y%m%d%H%M%S)"
  fi
  
  # Clone from GitHub (public) then update remote to gitea (private)
  git clone https://github.com/itsgiff/nixcfg.git "$HOME/.nixcfg"
  cd "$HOME/.nixcfg"
  git remote set-url origin git@gitea:paul/nixcfg.git
  echo "Repository cloned and remote updated to use gitea."
}

# Enable experimental features
enable_experimental() {
  echo "Enabling experimental features for nix-command and flakes..."
  mkdir -p "$HOME/.config/nix"
  echo 'experimental-features = nix-command flakes' > "$HOME/.config/nix/nix.conf"
}

# Apply flake configuration
apply_flake() {
  local hostname=$1
  echo "Applying flake configuration for $hostname..."
  cd "$HOME/.nixcfg"
  sudo nixos-rebuild switch --flake ".#$hostname"
}

# Restore the SSH keys modules/ssh.nix names (~/.ssh/admin, infra, personal,
# services). The gitea key unlocks everything else (nixcfg pushes, ~/.voice).
# On the x1 the master copy is on the Synology (/mnt/data/ssh-keys, mounted by
# the flake's nfs.nix) and the restic backup has them too; Bitwarden is the
# copy that works when neither Synology is reachable.
restore_ssh_keys() {
  if [[ -f "$HOME/.ssh/infra/infra_gitea_ed25519" ]]; then
    echo "SSH keys already in place. Skipping."
    return
  fi
  local src=/mnt/data/ssh-keys
  if [[ -d "$src/infra" ]]; then
    read -r -p "Copy SSH keys from the Synology ($src)? [y/N]: " confirm < /dev/tty
    if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
      mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
      for d in admin infra personal services; do
        [[ -d "$src/$d" ]] && cp -R "$src/$d" "$HOME/.ssh/"
      done
      # Synology thumbnail folders, then owner-only permissions
      find "$HOME/.ssh" -name '@eaDir' -prune -exec rm -rf {} +
      find "$HOME/.ssh" -type d -exec chmod 700 {} +
      find "$HOME/.ssh" -type f ! -name '*.pub' -exec chmod 600 {} +
      echo "SSH keys copied."
      return
    fi
  fi
  echo "Restore ~/.ssh/admin, infra, personal and services from Bitwarden"
  echo "(or the Synology's data/ssh-keys share), then run: restorecheck"
}

# Clone the private voice samples (gitea:paul/voice-samples) to ~/.voice.
# Needs the gitea key and the ~/.ssh/config Home Manager writes on the first
# switch, and the home network or the VPN.
clone_voice() {
  if [[ -d "$HOME/.voice/.git" ]]; then
    echo "~/.voice already cloned. Skipping."
    return
  fi
  if [[ -f "$HOME/.ssh/infra/infra_gitea_ed25519" && -f "$HOME/.ssh/config" ]] \
     && git clone gitea:paul/voice-samples.git "$HOME/.voice"; then
    echo "~/.voice cloned."
  else
    echo "Couldn't clone ~/.voice yet. Once the keys are in place and Gitea is"
    echo "reachable: git clone gitea:paul/voice-samples.git ~/.voice"
  fi
}

# Initialize fish shell enhancements (optional)
setup_fish() {
  read -r -p "Would you like to set up fish shell enhancements? [y/N]: " setup_fish_confirm < /dev/tty
  if [[ "$setup_fish_confirm" == "y" || "$setup_fish_confirm" == "Y" ]]; then
    if command -v fish &> /dev/null; then
      echo "Setting up fish shell enhancements..."
      curl -L https://raw.githubusercontent.com/oh-my-fish/oh-my-fish/master/bin/install | fish
      fish -c "omf install theme edan"
    else
      echo "Fish shell not found. Skipping fish setup."
    fi
  else
    echo "Skipping fish shell enhancements."
  fi
}

# Main execution
main() {
  # Get hostname
  hostname=$(prompt_hostname)
  
  # Basic setup for NixOS systems
  if [[ "$hostname" != "macbook" ]]; then
    backup_configs
    update_hostname "$hostname"
    add_git
    apply_config
  else
    echo "macOS detected. Skipping NixOS-specific configuration steps."
  fi
  
  # Get repos and setup flakes
  clone_repo
  enable_experimental
  
  # Apply flake for NixOS systems (macOS will need nix-darwin install first)
  if [[ "$hostname" != "macbook" ]]; then
    apply_flake "$hostname"
    # Files nixcfg relies on but can't rebuild (see restorecheck)
    restore_ssh_keys
    clone_voice
  else
    echo "For macOS, please follow the nix-darwin installation steps before applying the flake."
    echo "See: https://github.com/nix-darwin/nix-darwin"
    echo "After the first switch: restore ~/.ssh from Time Machine or Bitwarden,"
    echo "clone ~/.voice (git clone gitea:paul/voice-samples.git ~/.voice), turn on"
    echo "Time Machine, then run: restorecheck"
  fi
  
  # Optional setup
  setup_fish
  
  echo "=== Setup Complete ==="
  echo "Your Nix configuration has been initialized."
  
  echo ""
  echo "You may need to restart your system or login again for all changes to take effect."
  if [[ "$hostname" != "macbook" ]]; then
    echo "To bring back the rest (GPG, sign-ins, keyring, WireGuard, Documents, src):"
    echo "restore /etc/restic/password from Bitwarden, then"
    echo "  sudo restic-x1 restore latest --target /"
  fi
  echo "Check what's still missing with: restorecheck"
}

# Run main function
main