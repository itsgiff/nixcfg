{ config, pkgs, lib, inputs, hostname, ... }:

let
  username = "paul";
in
{
  home.username = username;
  home.homeDirectory =
    if pkgs.stdenv.hostPlatform.isDarwin then "/Users/${username}" else "/home/${username}";

  # Application preferences
  imports = [
    ../../modules/fastfetch.nix
    ../../modules/git.nix
    ../../modules/ssh.nix
    ../../modules/vscode.nix
    ../../modules/ai/claude-code.nix
    ../../modules/ai/skills.nix
    ../../modules/ai/local.nix
    ../../modules/ai/mcp.nix
    ../../modules/ai/herdr.nix
    ./fish.nix

    # Host-specific Home Manager settings (hosts/x1/home.nix, hosts/macbook/home.nix)
    (../../hosts + "/${hostname}/home.nix")
  ];

  # Home Manager release
  home.stateVersion = "24.11";

  # Basic packages that don't need dedicated modules
  home.packages = with pkgs; [
    htop
    ripgrep
    fastfetch

    # Git hooks for repos that use pre-commit (e.g. claude-host).
    # pre-commit fetches most hook tools itself; gitleaks runs as a system binary.
    pre-commit
    gitleaks
  ];

  # Dotfiles (if needed)
  home.file = {};

  # No standalone home-manager command: Home Manager runs inside nixSwitch
  # (NixOS/nix-darwin module), and rollbacks go through system generations.
}
