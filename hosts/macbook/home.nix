{ config, pkgs, lib, ... }:

{
  # macOS-specific Home Manager configuration
  home.sessionVariables = {
    # Add any macOS-specific environment variables here
  };
  
  home.packages = with pkgs; [
    python3
    nodejs    # `node` for the Codex plugin's hooks (modules/ai/claude-code.nix); fnm's node, if set up, wins in fish
  ];

  # Copy Home Manager apps (VS Code) into ~/Applications/Home Manager Apps
  # instead of symlinking them, so Spotlight and the Apps launcher find them.
  # home.stateVersion 24.11 still defaults to linkApps; 25.11+ defaults to this.
  targets.darwin.linkApps.enable = false;
  targets.darwin.copyApps.enable = true;
}
