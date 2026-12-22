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
    "hindepoint-opportunity"
  ];
  phoneSkills = lib.filterAttrs
    (name: _: builtins.elem name ([ "voice" "marten-food-check" ] ++ hindepoint))
    skills;

  # Phone bundles: phone skills uploaded to the apps as one skill, since each
  # app takes one skill per zip. The first skill leads: its folder becomes the
  # bundle, under the bundle's name and description, and every other skill's
  # SKILL.md (front matter dropped) goes in roles/<skill>.md. The laptops
  # still get them as separate skills.
  phoneBundles = {
    hindepoint = {
      skills = hindepoint;
      description = "Hindepoint house rules plus the CEO, CMO, CRO, product management, consulting and opportunity review roles. Use for any work on Paul's company Hindepoint (priorities, positioning and copy, leads and proposals, Solutions apps, consulting delivery from onboarding to invoicing and closure, operating procedures, grading new ideas for the roadmap). Drafts only; Paul approves anything that spends, sends or publishes.";
    };
  };

  # Bundles with the members that are phone skills, and none left empty.
  bundles = lib.filterAttrs (_: b: b.members != [ ])
    (lib.mapAttrs (_: b: b // { members = lib.filter (n: phoneSkills ? ${n}) b.skills; })
      phoneBundles);
  bundled = lib.concatMap (b: b.members) (lib.attrValues bundles);
  singles = lib.filterAttrs (name: _: !builtins.elem name bundled) phoneSkills;

  # A skill's version: the start of the hash of its own store path, which
  # changes when, and only when, a file in its folder changes.
  version = name: path: builtins.unsafeDiscardStringContext
    (builtins.substring 0 12
      (baseNameOf (builtins.path { inherit path; name = "skill-${name}"; })));

  # A bundle's version changes when a member's version, the member list or
  # the description does. Bump "bundle-v1" when the way bundles are built changes.
  bundleVersion = name: b: builtins.substring 0 12 (builtins.hashString "sha256"
    (lib.concatStringsSep "\n" ([ "bundle-v1" name b.description ]
      ++ map (n: "${n} ${version n phoneSkills.${n}}") b.members)));

  # SKILL.md without its front matter, and a skill's description, for the
  # bundle build.
  body = file: "awk 's == 2 { print; next } /^---$/ { s++ }' ${file}";
  descriptionOf = file:
    "awk 's == 1 && /^description:/ { sub(/^description: */, \"\"); print } /^---$/ { s++ }' ${file}";

  # Shell lines that put one upload's folder in $out/<name>.
  singleFolder = name: path: ''
    cp -r ${path} $out/${name}
  '';
  bundleFolder = name: b:
    let
      lead = builtins.head b.members;
      roles = builtins.tail b.members;
      onlySkillMd = n: builtins.attrNames (builtins.readDir phoneSkills.${n}) == [ "SKILL.md" ];
    in
    lib.throwIf (!lib.all onlySkillMd roles)
      "Phone bundle ${name}: every skill after the first (${lib.concatStringsSep ", " roles}) must hold only a SKILL.md"
      ''
        cp -r ${phoneSkills.${lead}} $out/${name}
        chmod -R u+w $out/${name}
        mkdir -p $out/${name}/roles
        ${lib.concatMapStrings (n: ''
          ${body "${phoneSkills.${n}}/SKILL.md"} > $out/${name}/roles/${n}.md
        '') roles}
        {
          printf -- '---\nname: %s\ndescription: %s\n---\n' ${name} ${lib.escapeShellArg b.description}
          ${body "${phoneSkills.${lead}}/SKILL.md"}
          printf '\n## Roles in this skill\n\n'
          printf 'The other skills of this bundle are files here. Where the text names\n'
          printf 'one of them, read its file in roles/ instead:\n\n'
          ${lib.concatMapStrings (n: ''
            printf -- '- `roles/%s.md`: %s\n' ${n} "$(${descriptionOf "${phoneSkills.${n}}/SKILL.md"})"
          '') roles}
        } > SKILL.md
        mv SKILL.md $out/${name}/SKILL.md
      '';

  # Every upload: a phone skill on its own, or a bundle. name -> { version, folder }.
  phoneUploads =
    lib.throwIf (lib.any (n: singles ? ${n}) (lib.attrNames bundles))
      "A phone bundle has the same name as a phone skill outside it"
      (lib.mapAttrs (name: path: { version = version name path; folder = singleFolder name path; }) singles
        // lib.mapAttrs (name: b: { version = bundleVersion name b; folder = bundleFolder name b; }) bundles);

  # local/uploads.tsv rows: skill, app, version, date. # lines are comments.
  uploadsFile = dir + "/uploads.tsv";
  uploads = lib.optionals (builtins.pathExists uploadsFile)
    (map (lib.splitString "\t")
      (lib.filter (line: line != "" && !lib.hasPrefix "#" line)
        (lib.splitString "\n" (builtins.readFile uploadsFile))));

  # Apps that don't have this version of the upload yet.
  staleApps = name: v:
    lib.filter
      (app: !lib.any (row: lib.take 3 row == [ name app v ]) uploads)
      phoneApps;

  # One folder and one zip per upload (the zip's root is the skill's folder,
  # which all three apps expect), plus manifest.tsv: skill, version.
  # Fixed 1980 timestamps keep a zip byte-identical while the skill is.
  uploadBundle = pkgs.runCommand "skill-uploads" { nativeBuildInputs = [ pkgs.zip ]; } ''
    mkdir -p $out
    ${lib.concatStrings (lib.mapAttrsToList (name: u: ''
      ${u.folder}
      chmod -R u+w $out/${name}
      find $out/${name} -exec touch -h -d @315532800 {} +
      (cd $out && find ${name} -type f | LC_ALL=C sort | TZ=UTC zip -X -q ${name}.zip -@)
      printf '%s\t%s\n' ${name} ${u.version} >> $out/manifest.tsv
    '') phoneUploads)}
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
    (name: u:
      let apps = staleApps name u.version; in
      lib.optional (apps != [ ])
        "Skill ${name} (version ${u.version}) isn't uploaded to ${lib.concatStringsSep ", " apps} yet: run `skillpush --all`, upload the zips, then `skillpush --done-all` and commit modules/ai/local/uploads.tsv.")
    phoneUploads);
}
