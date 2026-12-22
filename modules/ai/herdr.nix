# ~/.nixcfg/modules/ai/herdr.nix
# Herdr, the terminal multiplexer for coding agents (the TUI, command `herdr`),
# on both machines from nixpkgs. The separate desktop app isn't installed.
#
# ~/.config/herdr/config.toml is a read-only link to the settings below, so
# changes in Herdr's settings screen can't save: declare them here
# (`herdr --default-config` lists every option).
#
# Claude Code and Codex need no setup: Herdr reads their state from the screen.
# Don't run `herdr integration install` or use the integrations tab in its
# settings: they write hooks into the agents' own config, which claude-code.nix,
# skills.nix and mcp.nix manage.
{ ... }:

{
  programs.herdr = {
    enable = true;

    settings = {
      # Skip the first-run screen; its answers couldn't be saved
      onboarding = false;
      # nixpkgs sets the version, so don't look for newer ones
      update.version_check = false;
    };
  };
}
