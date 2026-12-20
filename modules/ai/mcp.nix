# ~/.nixcfg/modules/ai/mcp.nix
# MCP servers for Claude Code and Codex, the same on both machines. Home
# Manager writes them to ~/.config/mcp/mcp.json and the `claude` wrapper loads
# them, next to the plugins. modules/ai/README.md has the steps to add or
# remove one.
#
# Never put a token or key in this file: it ends up in the Nix store and on
# the public GitHub mirror. Keep secrets in ~/.config/mcp-secrets/<name> on
# each machine and point env.<VAR>.file at it (see the github example).
#
# Codex reads its MCP servers from ~/.codex/config.toml, which the ChatGPT
# app also writes (model, plugins, its own server). So the file isn't a
# read-only link: mutableSettings merges these servers into it on every
# switch and keeps everything the app added. On a clash nixcfg wins, so a
# server listed here can't be changed in the app.
{ config, pkgs, ... }:

let
  secret = name: "${config.home.homeDirectory}/.config/mcp-secrets/${name}";
in
{
  programs.mcp = {
    enable = true;

    servers = {
      # NixOS, Home Manager and nix-darwin options and packages, looked up live
      # instead of from the model's memory (search.nixos.org, the Home Manager
      # and nix-darwin manuals, NixHub). Packaged in nixpkgs, so it's pinned
      # with the system and nothing is installed at run time.
      nixos = {
        command = "${pkgs.mcp-nixos}/bin/mcp-nixos";
      };

      # A browser Claude Code can drive (Microsoft's Playwright MCP): open a
      # page, click, fill forms, read what JavaScript renders, take screenshots.
      # The nixpkgs package brings its own Chromium, so it doesn't use or need
      # Google Chrome, and nothing is downloaded at run time. --isolated keeps
      # the profile in memory: every session starts signed out of everything
      # and nothing is saved to disk. The window is visible (headed) so you can
      # watch it; Claude Code asks before each browser action unless you allow it.
      playwright = {
        command = "${pkgs.playwright-mcp}/bin/playwright-mcp";
        args = [ "--isolated" ];
      };

      # Craft Anything (storytold/craft-anything): study how a website, app or
      # game works and rebuild it, as 320 tools. Its CLI comes with the app,
      # not from nixpkgs: the x1 wraps the AppImage (hosts/x1/craft-anything.nix)
      # and the Mac has the `craft-anything` cask, so point at each one's copy.
      # Clean room unless Deep mode is on in the app's settings. Started this
      # way it has no app window to ask in, so tools that run code (a rebuild,
      # a build command) refuse with consent_required: start builds in the app.
      # Don't run `craft-anything-cli setup`: it writes its own entries.
      craft-anything = {
        command =
          if pkgs.stdenv.hostPlatform.isDarwin then
            "/opt/homebrew/bin/craft-anything-cli"
          else
            "/run/current-system/sw/bin/craft-anything-cli";
        args = [ "mcp" ];
      };

      # Self-hosted n8n: build, run and inspect workflows. Remote (HTTP):
      # sign in from Claude Code with /mcp, no secret here.
      n8n = {
        url = "https://n8n.giff.ca/mcp-server/http";
      };

      # Examples. Uncomment one (or copy it), then switch.
      #
      # Needs a token, read from a file outside the repo when the server starts.
      # github = {
      #   command = "${pkgs.github-mcp-server}/bin/github-mcp-server";
      #   args = [ "stdio" ];
      #   env.GITHUB_PERSONAL_ACCESS_TOKEN.file = secret "github";
      # };
      #
      # Remote (HTTP): sign in from Claude Code with /mcp, no secret here.
      # context7 = {
      #   url = "https://mcp.context7.com/mcp";
      # };
      #
      # Only on npm: pin the version so both machines run the same one.
      # some-server = {
      #   command = "${pkgs.nodejs}/bin/npx";
      #   args = [ "-y" "some-mcp-server@1.2.3" ];
      # };
    };
  };

  programs.claude-code.enableMcpIntegration = true;

  programs.codex = {
    enableMcpIntegration = true;
    mutableSettings = true;
  };
}
