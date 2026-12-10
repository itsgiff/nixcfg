# ~/.nixcfg/modules/ai/local.nix
# Your own skills, agents and slash commands, written in this repo rather than
# pulled from someone else's (those are in skills.nix and claude-code.nix).
# Put the files in local/ and switch; modules/ai/README.md has the steps.
#
#   local/AGENTS.md                standing instructions for every session:
#                                  ~/.claude/CLAUDE.md and ~/.codex/AGENTS.md
#   local/skills/<name>/SKILL.md   skill for Claude Code and Codex
#   local/agents/<name>.md         Claude Code subagent (~/.claude/agents)
#   local/commands/<name>.md       Claude Code slash command /<name> (~/.claude/commands)
#   local/uploads.tsv              which version of each phone skill is uploaded
#                                  to the Claude, ChatGPT and Gemini apps
#
# Files and folders that don't exist yet are simply skipped. git add new
# files before nixSwitch: a flake only sees files git knows about, so an
# untracked file is silently left out.
{ lib, pkgs, ... }:

let
  dir = ./local;

  # Entries of local/<sub> of one type ("directory" or "regular"), or none
  # if the folder doesn't exist.
  entries = sub: type:
    let path = dir + "/${sub}"; in
    lib.optionalAttrs (builtins.pathExists path)
      (lib.filterAttrs (_: t: t == type) (builtins.readDir path));

  # local/skills/<name>/ -> { <name> = path; }
  skills = lib.mapAttrs (name: _: dir + "/skills/${name}") (entries "skills" "directory");

  # local/<sub>/<name>.md -> { <name> = path; } (README.md is skipped)
  markdown = sub:
    lib.mapAttrs'
      (file: _: lib.nameValuePair (lib.removeSuffix ".md" file) (dir + "/${sub}/${file}"))
      (lib.filterAttrs (file: _: lib.hasSuffix ".md" file && file != "README.md")
        (entries sub "regular"));

  # local/AGENTS.md, the same file for both agents. A read-only link, so
  # Claude Code's user-level memory (# notes, /memory) can't write to it.
  instructions = dir + "/AGENTS.md";
  context = lib.mkIf (builtins.pathExists instructions) instructions;

  # Phone skills: local skills that also go to your Claude, ChatGPT and Gemini
  # accounts, which is how they reach the apps on your phone. None of those
  # apps has an upload API, so nixcfg builds one zip per skill in
  # ~/.local/share/skill-uploads/ and warns on every switch until
  # local/uploads.tsv records the current version for each app.
  # `skillpush` copies the zips out and records the uploads.
  phoneApps = [ "claude" "chatgpt" "gemini" ];
  # The Hindepoint role skills (local/skills/hindepoint*), so they reach the
  # Claude Hindepoint project and ChatGPT as well as the laptops.
  hindepoint = [
    "hindepoint"
    "hindepoint-ceo"
    "hindepoint-cmo"
    "hindepoint-cro"
    "hindepoint-product-management"
    "hindepoint-consulting"
  ];
  phoneSkills = lib.filterAttrs
    (name: _: builtins.elem name ([ "voice" "marten-food-check" ] ++ hindepoint))
    skills;

  # A skill's version: the start of the hash of its own store path, which
  # changes when, and only when, a file in its folder changes.
  version = name: path: builtins.unsafeDiscardStringContext
    (builtins.substring 0 12
      (baseNameOf (builtins.path { inherit path; name = "skill-${name}"; })));

  # local/uploads.tsv rows: skill, app, version, date. # lines are comments.
  uploadsFile = dir + "/uploads.tsv";
  uploads = lib.optionals (builtins.pathExists uploadsFile)
    (map (lib.splitString "\t")
      (lib.filter (line: line != "" && !lib.hasPrefix "#" line)
        (lib.splitString "\n" (builtins.readFile uploadsFile))));

  # Apps that don't have this version of the skill yet.
  staleApps = name: path:
    lib.filter
      (app: !lib.any (row: lib.take 3 row == [ name app (version name path) ]) uploads)
      phoneApps;

  # One folder and one zip per phone skill (the zip's root is the skill's
  # folder, which all three apps expect), plus manifest.tsv: skill, version.
  # Fixed 1980 timestamps keep a zip byte-identical while the skill is.
  uploadBundle = pkgs.runCommand "skill-uploads" { nativeBuildInputs = [ pkgs.zip ]; } ''
    mkdir -p $out
    ${lib.concatStrings (lib.mapAttrsToList (name: path: ''
      cp -r ${path} $out/${name}
      chmod -R u+w $out/${name}
      find $out/${name} -exec touch -h -d @315532800 {} +
      (cd $out && find ${name} -type f | LC_ALL=C sort | TZ=UTC zip -X -q ${name}.zip -@)
      printf '%s\t%s\n' ${name} ${version name path} >> $out/manifest.tsv
    '') phoneSkills)}
  '';

  skillpush = pkgs.writeShellApplication {
    name = "skillpush";
    runtimeInputs = with pkgs; [ coreutils diffutils findutils gawk ]
      ++ lib.optional pkgs.stdenv.hostPlatform.isLinux xdg-utils;
    text = builtins.readFile ./skillpush.sh;
  };
in
{
  programs.claude-code = {
    inherit skills context;
    agents = markdown "agents";
    commands = markdown "commands";
  };

  # Codex has no agents or commands like Claude Code's; it gets the skills
  # and the standing instructions.
  programs.codex = {
    inherit skills context;
  };

  home.file.".local/share/skill-uploads" = lib.mkIf (phoneSkills != { }) {
    source = uploadBundle;
  };
  home.packages = [ skillpush ];

  # Shown at the end of every switch on both machines.
  warnings = lib.concatLists (lib.mapAttrsToList
    (name: path:
      let apps = staleApps name path; in
      lib.optional (apps != [ ])
        "Skill ${name} (version ${version name path}) isn't uploaded to ${lib.concatStringsSep ", " apps} yet: run `skillpush ${name}`, upload the zip, then `skillpush --done ${name}` and commit modules/ai/local/uploads.tsv.")
    phoneSkills);
}
