# ~/.nixcfg/modules/ai/skills.nix
# Local skills, the same on both machines, for Claude Code (~/.claude/skills)
# and Codex (~/.codex/skills). Each skill is linked on its own, so the folders
# stay writable: Claude Code's account sync (skills/synced/) and Codex's
# built-in skills (skills/.system/) keep working next to these.
#
# Sources are pinned flake inputs; fullUpdate moves them. To add a skill,
# add its source as an input (flake = false) and its name below. Skills from
# your claude.ai account sync by themselves and don't belong here. Never
# install with `npx skills add`: it writes unmanaged copies on one machine
# (Codex's to ~/.agents/skills, which this module doesn't own).
#
# Every switch also checks all skills, these and local/skills/, and stops
# with a message instead of linking a broken set: a name used twice (only one
# would be linked, or Home Manager would mangle both), or a SKILL.md whose
# name: doesn't match its folder or that has no description:. A healthy repo
# builds exactly as before.
{ lib, pkgs, inputs, ... }:

let
  # github:emilkowalski/skills (design and animation)
  emilkowalski = [
    "animate"
    "animate-expo"
    "animation-performance"
    "animation-vocabulary"
    "apple-design"
    "ask-emil"
    "ask-sonner"
    "break-ui"
    "choreograph"
    "emil-design-eng"
    "find-animation-opportunities"
    "gestures"
    "improve-animations"
    "learn-taste"
    "mobile-native"
    "pick-ui-library"
    "prototype"
    "remove-animations"
    "review-animations"
    "write-swift"
  ];

  # github:Jakeschincariol/founder-skill (test a business idea before launch:
  # board, CFO, pricing, buyer panel, launch and marketing plans)
  founder = [
    "founder-board"
    "founder-brand"
    "founder-cfo"
    "founder-competitors"
    "founder-consumer"
    "founder-launch"
    "founder-marketing"
    "founder-offer"
    "founder-ops"
    "founder-plan"
    "founder-pricing"
  ];

  # github:vercel-labs/skills (search skills.sh for a skill that fits a task).
  # Discovery only: local/AGENTS.md says to propose a patch here instead of
  # running `npx skills add`, and claude-code.nix denies it in Claude Code.
  vercel = [
    "find-skills"
  ];

  # github:olafkfreund/nix-skills (Home Manager, nix-darwin and the Nix
  # language, each with references copied from upstream docs at a recorded
  # commit). They read how a repo uses Home Manager before advising, and only
  # propose rebuilds. The repo's other skills (NixOS wiki, devenv, microvm,
  # nixpkgs packaging) don't fit this config.
  nix = [
    "home-manager"
    "nix-darwin"
    "nix-language"
  ];

  # Sources that keep skills in subfolders: skill name = its folder under
  # skills/ in that repo.

  # github:mattpocock/skills (stress-test a plan with questions, hand a session
  # to a fresh agent, write skills and AGENTS.md well). handoff only runs when
  # you call it, in both Claude Code and Codex. grill-me is left out: it only
  # calls grilling through Claude Code's Skill tool, which Codex doesn't have,
  # and grilling answers "grill me" by itself.
  mattpocock = {
    grilling = "productivity/grilling";
    handoff = "productivity/handoff";
    writing-for-agents = "productivity/writing-for-agents";
  };

  # github:openai/skills (security review of Python, JS/TS and Go code; runs
  # only when you ask for a security review)
  openai = {
    security-best-practices = ".curated/security-best-practices";
  };

  skills =
    lib.genAttrs emilkowalski (name: "${inputs.emilkowalski-skills}/skills/${name}")
    // lib.genAttrs founder (name: "${inputs.founder-skill}/skills/${name}")
    // lib.genAttrs vercel (name: "${inputs.vercel-skills}/skills/${name}")
    // lib.genAttrs nix (name: "${inputs.nix-skills}/skills/${name}")
    // lib.mapAttrs (_: dir: "${inputs.mattpocock-skills}/skills/${dir}") mattpocock
    // lib.mapAttrs (_: dir: "${inputs.openai-skills}/skills/${dir}") openai;

  # --- Checks ---------------------------------------------------------------

  # Your own skills, the folders local.nix links from local/skills/. Read here
  # only so the checks see every source.
  localDir = ./local/skills;
  local = lib.attrNames (lib.filterAttrs (_: type: type == "directory")
    (lib.optionalAttrs (builtins.pathExists localDir) (builtins.readDir localDir)));

  # Names listed more than once, across sources or within one list
  sources = {
    inherit emilkowalski founder vercel nix local;
    mattpocock = lib.attrNames mattpocock;
    openai = lib.attrNames openai;
  };
  allNames = lib.concatLists (lib.attrValues sources);
  duplicates = lib.unique (lib.filter (n: lib.count (m: m == n) allNames > 1) allNames);
  sourcesOf = n: lib.attrNames (lib.filterAttrs (_: names: lib.elem n names) sources);

  # The lines between a SKILL.md's opening and closing ---, or null
  frontmatter = dir:
    let
      file = "${dir}/SKILL.md";
      lines = lib.splitString "\n" (builtins.readFile file);
      end = lib.lists.findFirstIndex (l: lib.trim l == "---") null (lib.tail lines);
    in
    if builtins.pathExists file && lib.trim (lib.head lines) == "---" && end != null
    then lib.take end (lib.tail lines)
    else null;

  # A top-level key's value (quotes removed) and the line after it, or null
  field = fm: key:
    let
      i = lib.lists.findFirstIndex (lib.hasPrefix "${key}:") null fm;
      unquote = v: lib.removeSuffix "\"" (lib.removePrefix "\"" (lib.removeSuffix "'" (lib.removePrefix "'" v)));
    in
    if i == null then null else {
      value = unquote (lib.trim (lib.removePrefix "${key}:" (lib.elemAt fm i)));
      next = if i + 1 < lib.length fm then lib.elemAt fm (i + 1) else "";
    };

  # A description on its own line, or a > / | block with an indented first line
  hasDescription = fm:
    let
      d = field fm "description";
      block = lib.elem d.value [ "" ">" ">-" ">+" "|" "|-" "|+" ];
    in
    d != null && (if block then lib.hasPrefix " " d.next && lib.trim d.next != "" else true);

  problem = name: dir:
    let
      fm = frontmatter dir;
      n = field fm "name";
    in
    if fm == null then "${name}: no SKILL.md, or it doesn't start with a --- frontmatter block"
    else if n == null || n.value != name then
      "${name}: SKILL.md says name: ${if n == null then "(missing)" else n.value}, but its folder is ${name}"
    else if !hasDescription fm then "${name}: SKILL.md has no description:, so agents can't tell when to use it"
    else null;

  allSkills = skills // lib.genAttrs local (name: localDir + "/${name}");
  problems = lib.filter (p: p != null) (lib.mapAttrsToList problem allSkills);
in
{
  assertions = [
    {
      assertion = duplicates == [ ];
      message = "modules/ai: each skill name must be used once. Listed more than once: "
        + lib.concatMapStringsSep "; " (n: "${n} (in ${lib.concatStringsSep ", " (sourcesOf n)})") duplicates
        + ". Drop one from its list in skills.nix, or rename the folder in local/skills/.";
    }
    {
      # Skipped while names clash: a clashing local skill would be checked twice
      assertion = duplicates != [ ] || problems == [ ];
      message = "modules/ai: fix these skills (folder name: problem):\n  "
        + lib.concatStringsSep "\n  " problems;
    }
  ];

  programs.claude-code.skills = skills;

  # The CLI and skills are managed here. MCP servers are merged into
  # ~/.codex/config.toml by mcp.nix; the ChatGPT app writes the rest of it.
  programs.codex = {
    enable = true;
    package = pkgs.codex;
    inherit skills;

    # ~/.codex/rules/nixcfg.rules: Codex refuses the skills CLI's installs,
    # like permissions.deny in claude-code.nix. `npx skills find` still runs.
    # Codex checks match/not_match when it loads the file. Your own "always
    # allow" answers go to default.rules, which stays writable.
    rules.nixcfg = ''
      prefix_rule(
          pattern = ["npx", ["skills", "skills@latest"], ["add", "update", "remove"]],
          decision = "forbidden",
          justification = "Skills are declared in nixcfg (modules/ai/skills.nix). Propose a skills.nix patch instead.",
          match = ["npx skills add owner/repo -g -y", "npx skills@latest update", "npx skills remove find-skills"],
          not_match = ["npx skills find react"],
      )

      prefix_rule(
          pattern = ["npx", "-y", ["skills", "skills@latest"], ["add", "update", "remove"]],
          decision = "forbidden",
          justification = "Skills are declared in nixcfg (modules/ai/skills.nix). Propose a skills.nix patch instead.",
          match = ["npx -y skills add owner/repo"],
          not_match = ["npx -y skills find react"],
      )
    '';
  };
}
