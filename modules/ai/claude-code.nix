# ~/.nixcfg/modules/ai/claude-code.nix
# Claude Code on both machines: the same binary (sadjow/claude-code-nix) and
# the same user settings (~/.claude/settings.json, a read-only Home Manager
# link). Change user settings here, not in Claude Code: /config, /model and
# "always allow" at user level can't save. Per-project settings
# (.claude/settings.local.json) still work as usual.
#
# Plugins come from pinned flake inputs and load through the wrapper's
# --plugin-dir, so /plugin install and enable/disable don't apply to them:
# add or remove a plugin here.
#
# Mac sign-in links (claude-cli://) open ~/Applications/Claude Code URL
# Handler.app, which Claude Code creates with a link to the exact store path
# that first ran it. Claude Code doesn't update that link when it's upgraded,
# so it goes stale (and breaks once garbage collection removes that version).
# Every switch points it at the installed Claude Code and re-registers it.
{ config, lib, pkgs, inputs, ... }:

{
  programs.claude-code = {
    enable = true;
    package = inputs.claude-code-nix.packages.${pkgs.stdenv.hostPlatform.system}.default;

    settings = {
      model = "opus";
      theme = "dark";
      tui = "fullscreen";
      agentPushNotifEnabled = true;

      # The voice skill reads private writing samples from ~/.voice (a clone
      # of gitea:paul/voice-samples, outside this repo); allow that without a
      # prompt every time.
      permissions.allow = [ "Read(~/.voice/**)" ];

      # Skills are declared in skills.nix. The find-skills skill would install
      # what it finds with the skills CLI, which writes unmanaged copies on
      # this machine only; block that, but keep `npx skills find`.
      permissions.deny = [
        "Bash(npx skills add:*)"
        "Bash(npx skills update:*)"
        "Bash(npx skills remove:*)"
        "Bash(npx -y skills add:*)"
        "Bash(npx skills@latest add:*)"
      ];
    };

    # Named, so each plugin's directory keeps a stable name across updates
    plugins = {
      code-review = "${inputs.claude-plugins-official}/plugins/code-review";
      frontend-design = "${inputs.claude-plugins-official}/plugins/frontend-design";
      skill-creator = "${inputs.claude-plugins-official}/plugins/skill-creator";
      claude-code-setup = "${inputs.claude-plugins-official}/plugins/claude-code-setup";
      claude-md-management = "${inputs.claude-plugins-official}/plugins/claude-md-management";
      superpowers = "${inputs.superpowers}";       # obra/superpowers (listed in claude-plugins-official)
      # openai/codex-plugin-cc: /codex:review and friends, run by the Codex CLI
      # from skills.nix. Its scripts and hooks need `node` on PATH. The review
      # gate (Codex reviews every Claude turn) is off unless you run
      # `/codex:setup --enable-review-gate` in a repo; leave it off.
      codex = "${inputs.codex-plugin-cc}/plugins/codex";
      sales = "${inputs.knowledge-work-plugins}/sales";
    };
  };

  home.activation.claudeCodeUrlHandler = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      app="$HOME/Applications/Claude Code URL Handler.app"
      # Skipped until Claude Code has created the app (first sign-in)
      if [ -d "$app/Contents/MacOS" ]; then
        run ln -sfn ${lib.escapeShellArg "${config.programs.claude-code.package}/bin/.claude-unwrapped"} "$app/Contents/MacOS/claude"
        run /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app"
      fi
    ''
  );
}
