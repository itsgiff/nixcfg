# modules/ai

Claude Code, the Codex CLI and Herdr, set up the same way on both machines through Home Manager.
This page is the how-to: each recipe below says which file to edit and which
commands to run, to add or remove an MCP server, skill, plugin, agent or slash
command.

## What lives where

| Layer | What | Managed by |
|---|---|---|
| Account | claude.ai skills, connectors, projects and memory; ChatGPT/Codex plugins and connectors | The Claude and ChatGPT apps. They sync to every device by themselves, so they stay out of nixcfg |
| Machine | Claude Code (binary, settings, plugins, MCP servers, skills, agents, slash commands, `~/.claude/CLAUDE.md`); Codex CLI, skills, `~/.codex/AGENTS.md`, the MCP servers in `~/.codex/config.toml` and `~/.codex/rules/nixcfg.rules`; Herdr and its settings | This folder |
| Project | `.claude/settings.json`, `.mcp.json`, `CLAUDE.md` / `AGENTS.md`, project skills in `.claude/skills/` | Committed in that project's own repo |
| App state | `~/.claude.json`, sessions, history, sign-ins, the rest of `~/.codex/config.toml` | Never managed (the apps rewrite these) |

| File | What it declares |
|---|---|
| `claude-code.nix` | Claude Code package, user settings (`~/.claude/settings.json`) and plugins; on the Mac, keeps the sign-in link handler pointed at the installed Claude Code |
| `mcp.nix` | MCP servers for Claude Code and Codex: `nixos` (option and package search), `playwright` (a browser), `craft-anything` (study and rebuild software; its CLI comes with the app) and `n8n` |
| `herdr.nix` | Herdr, the terminal multiplexer for coding agents, and its settings (see "Herdr" below) |
| `skills.nix` | Codex CLI from pinned nixpkgs and its rule against `npx skills add`, plus skills from other people's repos for Claude Code and Codex; checks every skill (these and `local/skills/`) on each switch |
| `local.nix` | Your own standing instructions, skills, agents and slash commands, read from `local/`; builds the upload zips for your phone skills (bundling the Hindepoint roles into one) and warns when one isn't uploaded (see "Your skills on your phone") |
| `skillpush.sh` | The `skillpush` command: copies those zips out and records each upload in `local/uploads.tsv` |
| `local/` | The files themselves: `AGENTS.md` (see "Standing instructions" below), `skills/<name>/SKILL.md`, `agents/<name>.md`, `commands/<name>.md`. Holds `skills/nixcfg/`, the house rules for working on this repo, `skills/voice/`, your writing voice (see "Your writing voice" below), `skills/marten-food-check/` (see "Marten food check" below), and the Hindepoint role skills `skills/hindepoint*/` (see "Hindepoint role skills" below). `uploads.tsv` records which version of each phone skill is in each app |

Plugins and MCP servers are passed by the `claude` command's wrapper
(`--plugin-dir`), so they apply to Claude Code started with `claude`. Claude
Desktop and claude.ai don't see them; they use your account's skills and
connectors.

The `codex` command comes from the pinned nixpkgs package on both machines.
Run `codex --version` after switching to verify it is on PATH. The ChatGPT app
owns sign-in state and most of `~/.codex/config.toml` (model, approvals,
plugins). nixcfg only merges the MCP servers from `mcp.nix` into that file on
each switch; the file stays writable and keeps what the app wrote.

## Every change, start to finish

```bash
cd ~/.nixcfg && git pull               # VPN first when away from home
# … make the edit from one of the recipes below …
git add -A modules/ai flake.nix        # new files must be tracked, or the flake ignores them
nix flake lock                         # only when you added or removed a flake input
nixSwitch
gcm "feat(ai): <what you added or removed>" && git push
```

Then on the other machine: `cd ~/.nixcfg && git pull && nixSwitch`.

Start a new `claude` session to pick up the change; Codex needs a new chat.
`nix flake lock` adds a new input to `flake.lock` (or drops a removed one)
without updating the others. If a switch fails, nothing has changed: fix the
file or `git restore` it.

## MCP servers (Claude Code and Codex)

MCP servers give Claude Code and Codex tools that reach outside them (GitHub, a
database, the NixOS option search). They're declared in `servers` in `mcp.nix`.
Home Manager writes them to `~/.config/mcp/mcp.json`, which the `claude`
wrapper loads, and merges the same list into `~/.codex/config.toml` on every
switch. That file stays writable, so the ChatGPT app keeps its own settings and
servers there. A server declared here wins over one with the same name added
in the app, so change it here, not in the app.

### Add an MCP server

Pick the first kind that fits, and add a block inside `servers = { … };`:

1. **Packaged in nixpkgs** (best: pinned with the system, nothing fetched at
   run time). Search with `nix search nixpkgs mcp`, then (this one, `nixos`,
   is already declared: mcp-nixos for NixOS, Home Manager and nix-darwin options):

   ```nix
   nixos = {
     command = "${pkgs.mcp-nixos}/bin/mcp-nixos";
   };
   ```

2. **Remote (HTTP) server**: just the URL. If it needs a sign-in, run `/mcp` in
   Claude Code and pick the server; the sign-in stays in Claude Code's own
   state, not in the repo.

   ```nix
   context7 = {
     url = "https://mcp.context7.com/mcp";
   };
   ```

3. **Only on npm**: run it with npx and pin the version, so both machines run
   the same one. npx servers also need `node` on PATH (`which node`).

   ```nix
   some-server = {
     command = "${pkgs.nodejs}/bin/npx";
     args = [ "-y" "some-mcp-server@1.2.3" ];
   };
   ```

The block's name (`nixos`, `context7`, …) is the name Claude Code and Codex
show. Then the steps in "Every change", with
`gcm "feat(ai): add <name> MCP server"`. In a new `claude` session, `/mcp` lists
it with its status; for Codex, run `codex mcp list`. A remote server that needs
a sign-in needs it once in each: `/mcp` in Claude Code, and
`codex mcp login <name>` for Codex (the ChatGPT app shows an **Authenticate**
button for it too).

### The browser (Playwright)

`playwright` in `mcp.nix` gives Claude Code a browser for what WebFetch can't
do: pages built by JavaScript, clicking, filling forms, screenshots. It's
Microsoft's Playwright MCP from nixpkgs, with its own Chromium on both
machines (it never touches Google Chrome or your profile). `--isolated` keeps
the browser profile in memory, so each session starts signed out and leaves
nothing on disk. The window opens where you can see it. Claude Code asks
before each browser action; answer "don't ask again" only for tools you're
happy to let it use freely (for example `browser_snapshot`). Ask for it by
name ("use the Playwright browser to …") when you want it instead of WebFetch.

### Craft Anything

`craft-anything` in `mcp.nix` runs `craft-anything-cli mcp`, the CLI that comes
with the Craft Anything app (the x1's wrapped AppImage, the Mac's cask), so it
needs the app installed on that machine. Its tools study a website, app or game
(Clean room unless Deep mode is on in the app's settings). Started from Claude
Code or Codex it has no app window to ask for approval, so tools that run code,
such as a rebuild, answer `consent_required` and do nothing: start builds in the
app and use these tools to inspect. Don't run `craft-anything-cli setup` or its Connect screen:
they write their own entries into `~/.claude.json` and `~/.codex/config.toml`.

### An MCP server that needs a token or key

Never write a secret in a `.nix` file: it ends up in the Nix store and on the
public GitHub mirror. Put it in a file on each machine instead (fish):

```fish
mkdir -p ~/.config/mcp-secrets && chmod 700 ~/.config/mcp-secrets
read -s -P 'Token: ' t; printf '%s' $t > ~/.config/mcp-secrets/github; set -e t
chmod 600 ~/.config/mcp-secrets/github
```

and point the server's variable at it. `secret "github"` in `mcp.nix` means
`~/.config/mcp-secrets/github` on whichever machine you're on:

```nix
github = {
  command = "${pkgs.github-mcp-server}/bin/github-mcp-server";
  args = [ "stdio" ];
  env.GITHUB_PERSONAL_ACCESS_TOKEN.file = secret "github";
};
```

The file is read each time the server starts. Do the `mkdir`/`read` step on both
machines; without the file, that server fails to start but the others work.

### Remove an MCP server

Delete its block from `servers` (or comment it out to keep it for later), then
the steps in "Every change". If it had a secret, also
`rm ~/.config/mcp-secrets/<name>` on both machines. The switch doesn't take a
removed server out of `~/.codex/config.toml` (it only adds and updates), so
also run `codex mcp remove <name>` on both machines.

### Only for one project

Put it in that repo's `.mcp.json` instead (`claude mcp add --scope project …`
from inside the repo writes it), and commit it there.

## Skills

A skill is a folder with a `SKILL.md`. Claude Code and Codex both get every
skill declared here, in `~/.claude/skills/<name>` and `~/.codex/skills/<name>`.
Those links are read-only: edit the source, then switch.

### Add a skill you write yourself

```bash
mkdir -p ~/.nixcfg/modules/ai/local/skills/my-skill
code ~/.nixcfg/modules/ai/local/skills/my-skill/SKILL.md
```

```markdown
---
name: my-skill
description: What it does and when to use it. The agent picks skills by this line, so be specific.
---

# My skill

The steps, rules or reference the agent should follow.
```

The folder name is the skill name (lowercase, hyphens). Scripts or reference
files the skill uses go in the same folder. The `skill-creator` plugin can write
a first draft: ask Claude Code for one, then move the folder here.

Then the steps in "Every change", with `gcm "feat(ai): add my-skill skill"`.

### Remove a skill you wrote

```bash
cd ~/.nixcfg && git rm -r modules/ai/local/skills/my-skill && nixSwitch && gcm "feat(ai): remove my-skill skill" && git push
```

### Add skills from someone else's repo

1. Find the repo and the folder that holds the skill folders (each with a
   `SKILL.md`), e.g. `github:owner/repo` with skills under `skills/`.
2. In `flake.nix`, next to `emilkowalski-skills`:

   ```nix
   owner-skills = {
     url = "github:owner/repo";
     flake = false;
   };
   ```

3. In `skills.nix`, add a list of the skills you want under the `emilkowalski`
   list, and merge it into `skills`:

   ```nix
   # github:owner/repo (what they're for)
   owner = [
     "skill-a"
     "skill-b"
   ];

   skills =
     lib.genAttrs emilkowalski (name: "${inputs.emilkowalski-skills}/skills/${name}")
     // lib.genAttrs owner (name: "${inputs.owner-skills}/skills/${name}");
   ```

   Change `skills/` to wherever that repo keeps them. If the repo keeps its
   skills in subfolders (like `mattpocock` and `openai`), map each name to its
   folder instead, and add the source to `sources` with `lib.attrNames` so the
   checks see it:

   ```nix
   owner = {
     skill-a = "category/skill-a";
   };

   # in skills:
   // lib.mapAttrs (_: dir: "${inputs.owner-skills}/skills/${dir}") owner

   # in sources:
   owner = lib.attrNames owner;
   ```
4. The steps in "Every change", including `nix flake lock`.

Skill names must be unique across all sources, including `local/skills/`.
`nixSwitch` checks this and stops with the clashing name and its sources, so
nothing is linked until you drop one. It also stops on a skill whose `SKILL.md`
has no `description:` or whose `name:` doesn't match its folder (see
"Checking").

### Find a skill to add

`find-skills` (from `vercel-labs/skills`) lets Claude Code and Codex search
[skills.sh](https://skills.sh/) when you ask "is there a skill for X". Use it
to find one, then add it with the recipe above. Never install with
`npx skills add`: it puts an unmanaged copy on that machine only (Codex's goes
to `~/.agents/skills`, which nixcfg doesn't own) and writes
`~/.agents/.skill-lock.json`. `local/AGENTS.md` tells both agents this, and
Claude Code denies `npx skills add`, `update` and `remove`
(`permissions.deny` in `claude-code.nix`), and Codex refuses them through
`~/.codex/rules/nixcfg.rules` (`rules` in `skills.nix`). `npx skills find`
needs Node, which both machines have from Nix (`nodejs`). `aiaudit` shows any stray
`~/.agents/.skill-lock.json`.

### Nix reference skills

`home-manager`, `nix-darwin` and `nix-language` (from `olafkfreund/nix-skills`,
input `nix-skills`) give both agents upstream reference for Home Manager,
nix-darwin and the Nix language. Each keeps its references copied from the
upstream docs, with the source commit and hashes in `sources.json`. They work
alongside the `nixcfg` skill (this repo's house rules, which win where the two
differ) and the `nixos` MCP server (live option and package search). The
`home-manager` skill checks how Home Manager is installed first, so it follows
the module setup used here (switch with `nixSwitch`, never `home-manager
switch`).

### Planning, handoff and security skills

- `grilling` (`mattpocock/skills`): say "grill me" on a plan and the agent asks
  questions in rounds, each with its recommended answer, until every decision
  is settled. Use it before asking for a patch.
- `handoff` (same repo): `/handoff` in Claude Code, or "use the handoff skill"
  in Codex, writes the session up in a file in your temp folder so a fresh
  session, the other agent or the other laptop can pick it up. It never runs
  on its own.
- `writing-for-agents` (same repo): loads when you write or edit a skill,
  `AGENTS.md` or `CLAUDE.md`, such as `local/AGENTS.md` or the skills in
  `local/skills/`.
- `security-best-practices` (`openai/skills`): a security review of Python,
  JS/TS or Go code, only when you ask for one.

### Remove skills from someone else's repo

Delete the names from their list in `skills.nix`. If none are left from that
repo, also remove the list, its `// lib.genAttrs …` line and the input in
`flake.nix`, then run the steps in "Every change", including `nix flake lock`.

### Update skills from someone else's repo

`fullUpdate` updates them along with everything else. Just one source:

```bash
cd ~/.nixcfg && nix flake update owner-skills && nixSwitch && gcm "chore(flake): update owner-skills" && git push
```

## Claude Code plugins

A plugin bundles skills, slash commands, agents, hooks and MCP servers. They're
listed in `plugins` in `claude-code.nix`. Don't use `/plugin install` or
`/plugin enable`: `settings.json` is read-only, and plugins installed that way
would exist on one machine only.

### Add a plugin

- **From a marketplace already in the flake** (`claude-plugins-official`,
  `knowledge-work-plugins`): browse
  [claude-plugins-official/plugins](https://github.com/anthropics/claude-plugins-official/tree/main/plugins)
  or [knowledge-work-plugins](https://github.com/anthropics/knowledge-work-plugins),
  then add a line to `plugins`:

  ```nix
  "${inputs.claude-plugins-official}/plugins/<name>"
  "${inputs.knowledge-work-plugins}/<name>"
  ```

  Some entries in the official marketplace only point at another repo (its
  `.claude-plugin/marketplace.json` gives a GitHub `source`). Add those as their
  own input, like `superpowers`.
- **From any other repo:** add it as an input with `flake = false` and add
  `"${inputs.<input>}"` to `plugins`, or `"${inputs.<input>}/<subfolder>"` if the
  plugin (the folder with `.claude-plugin/plugin.json`) isn't at the top.

Then the steps in "Every change" (`nix flake lock` if you added an input), with
`gcm "feat(ai): add <name> plugin"`. In a new `claude` session, the plugin's
commands show up when you type `/`.

### Remove a plugin

Delete its line from `plugins`. If it was the last plugin from that input,
remove the input from `flake.nix` too. Then the steps in "Every change",
including `nix flake lock`.

### Codex from Claude Code

`codex` (`openai/codex-plugin-cc`, input `codex-plugin-cc`) lets Claude Code
hand work to the Codex CLI from `skills.nix`, with your Codex sign-in, config
and usage limits:

- `/codex:review` (or `--base main`): a read-only Codex review of your changes.
  `/codex:adversarial-review <focus>` questions the design instead.
- `/codex:rescue <task>`: Codex works on the task and may edit files, unless
  you ask for read-only. Claude can also start this one by itself when it's
  stuck (the `codex-rescue` agent).
- `/codex:status`, `/codex:result`, `/codex:cancel`: background jobs.
  `/codex:transfer`: continue the current session in Codex.
- `/codex:setup`: checks Node, Codex and the sign-in. If it says you're signed
  out, run `codex login`.

It needs Node 18.18 or later as `node` on PATH: the x1 has `nodejs`
system-wide, the Mac gets it from `hosts/macbook/home.nix`. While a `/codex:`
command runs, it may run `node` (and, for reviews, `git`) without asking.

Leave the review gate off: `/codex:setup --enable-review-gate` makes Codex
review every Claude turn in that repo and can loop through your usage limits.
It's off by default and stored per repo, outside nixcfg; `/codex:setup` shows
it, and `/codex:setup --disable-review-gate` turns it off.

## Standing instructions (Claude Code and Codex)

`local/AGENTS.md` holds the rules every session should follow, in any repo:
ask before committing or sending anything, say which machine you're on, short
plain answers, `[VERIFY]` for missing facts, and no `npx skills add`, then
sections on communication, thoroughness, working style, building, code and
tests and project organization. The routing rules refer to the private Notion Project Map without copying its contents here. `local.nix` links the same file to
`~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md`, so both agents read identical
text. Skills load only for certain tasks; this file loads every time, so keep
it short.

To change a rule, edit `local/AGENTS.md`, then the steps in "Every change",
with `gcm "feat(ai): <what changed> in the standing instructions"`. Both links
are read-only, so Claude Code's user-level memory (`#` notes, `/memory`, the
`claude-md-management` plugin at user level) can't save there: add the rule
here instead. Project-level `CLAUDE.md`/`AGENTS.md` files still work as usual.

The GitHub mirror is public, so the file holds rules only, nothing private.
claude.ai, ChatGPT and Gemini don't read it; paste it into their custom
instructions by hand if you want it there too. Gemini CLI (`~/.gemini/GEMINI.md`)
isn't wired up because it isn't installed.

## Your own agents and slash commands (Claude Code only)

Codex has no equivalent, so these go to Claude Code only.

### Add a subagent

`modules/ai/local/agents/<name>.md`:

```markdown
---
name: reviewer
description: When Claude should hand work to this agent.
tools: Read, Grep, Glob
---

The agent's instructions.
```

`tools` is optional (it gets every tool without it). After the switch it's in
`~/.claude/agents/` and in Claude Code's `/agents` list.

### Add a slash command

`modules/ai/local/commands/<name>.md` becomes `/<name>`:

```markdown
---
description: One line shown in the / menu.
---

What to do. $ARGUMENTS is replaced by whatever you type after the command.
```

### Remove either

```bash
cd ~/.nixcfg && git rm modules/ai/local/agents/<name>.md && nixSwitch && gcm "feat(ai): remove <name> agent" && git push
```

(`local/commands/` for a command.)

## Herdr

`herdr` runs several agents side by side in one terminal and shows which are
working, done or waiting for you. Start it with `herdr`, then run `claude` or
`codex` in a pane. Detach with `ctrl+b` then `q` (the agents keep running) and
run `herdr` again to come back; `ctrl+b` then `?` lists the keys, and
`herdr server stop` ends everything.

- **Settings** are declared in `herdr.nix`; `~/.config/herdr/config.toml` is a
  read-only link, so Herdr's settings screen can't save. `herdr --default-config`
  lists the options, and `herdr config check` checks the file.
- **No integrations:** Herdr reads Claude Code's and Codex's state from the
  screen. Don't run `herdr integration install` or use the integrations tab in
  its settings: they write hooks into `~/.claude/settings.json` (a read-only
  link) and `~/.codex`. Without them, a Herdr restart doesn't reopen the agent
  sessions; use `claude --resume` or `codex resume`.
  `herdr integration status` should say `not installed` for both.
- **Updates** come from nixpkgs with `fullUpdate`; `herdr update` refuses to run.
  Herdr still fetches its screen-detection rules from herdr.dev. To stop that,
  set `update.manifest_check = false` in `herdr.nix`.

To remove it, delete `herdr.nix` and its line in `users/paul/home.nix`, then
the steps in "Every change".

## Things that stay manual

- **claude.ai skills and connectors:** add or remove them in the Claude app.
  They sync to Claude Desktop, claude.ai and Claude Code by themselves (on the
  Mac, Claude Code keeps copies in `~/.claude/skills/synced/`). Don't put them here as well,
  except your own skills listed in `phoneSkills`: those live here and are uploaded with
  `skillpush` (see "Your skills on your phone").
- **ChatGPT/Codex plugins, connectors and settings:** the **Plugins** tab and
  settings in the ChatGPT app. The app owns `~/.codex/config.toml`; nixcfg
  only merges its MCP servers into it.
- **Per-project setup:** commit it in that project's repo (`.claude/`,
  `.mcp.json`, `AGENTS.md`), not here.
- **Claude Desktop MCP servers:** Claude Desktop rewrites its own
  `claude_desktop_config.json`, so it isn't linked from here. Use your claude.ai
  connectors there.
- **MCP secrets:** the files in `~/.config/mcp-secrets/`, made by hand on each
  machine.

## Checking

- Every switch checks all skills first (`skills.nix`). It stops, naming each
  skill and what's wrong, if a name is used by two sources or listed twice, or
  if a `SKILL.md` doesn't start with a `---` block, has a `name:` that isn't
  its folder name, or has no `description:`. A third-party update can trip it
  too: run `nix flake update <input>` again later, or drop that skill.
- `aiaudit` on both machines lists every skill, plugin copy and config file; the
  same `content_sha` in both `skills.tsv` files means identical skills.
- Its **Context budget** table shows how much every Claude Code and Codex
  session starts with (skill names and descriptions, plus the standing
  instructions) and the five longest descriptions. Check it after adding a
  skill source; trim or drop skills if it keeps growing.
- `ls -l ~/.claude/skills ~/.codex/skills` shows which skills are Nix links.
- `ls -l ~/.claude/CLAUDE.md ~/.codex/AGENTS.md` shows the standing
  instructions as Nix links.
- If a new agent, command or skill has the same name as a file you made by hand,
  Home Manager renames yours to `*.hm-bak`:
  `find ~/.claude ~/.codex -name '*.hm-bak'`.

## Your writing voice

`local/skills/voice/` teaches Claude Code and Codex how you write. `SKILL.md`
holds the core voice (rhythm, banned phrases, `[VERIFY]` for any missing fact,
no invented feelings), and `references/` has one file per kind of writing:
`offers.md`, `letters.md`, `career.md` and `personal-and-texts.md`. The agent
opens only the one the task needs.

These files are public on the GitHub mirror, so they hold rules only. Real
samples and career facts live in a private Gitea repo, `paul/voice-samples`,
cloned to `~/.voice` on each machine:

```
~/.voice/offers/    ~/.voice/letters/    ~/.voice/texts/    one sample per file
~/.voice/career/facts.md                                     real roles, dates and numbers
```

```fish
git clone gitea:paul/voice-samples ~/.voice    # once per machine
```

The skill reads 2 or 3 samples from `~/.voice` when it exists and works without
it. Claude Code may read `~/.voice/**` without asking (`permissions.allow` in
`claude-code.nix`). Adding a sample is a commit and push in `~/.voice`; the
other machine picks it up with its next `fullUpdate` (or `git -C ~/.voice pull`),
with no switch. Changing a rule is a normal nixcfg change to
`local/skills/voice/`.

`nixinit.sh` doesn't clone `~/.voice`: on a new machine the `gitea` SSH alias
and keys only exist after the first switch, so clone it by hand after that.

claude.ai, ChatGPT and Gemini don't read these files. `voice` is a phone
skill, so `skillpush voice` gives you a zip to upload to each of them (see
below). There, the skill works without `~/.voice`.

## Your skills on your phone

The Claude, ChatGPT and Gemini apps on your phone only see skills in your
accounts, not these files. All three take the same skill zip, and none has an
upload API, so the upload is by hand and nixcfg keeps track of it:

- `phoneSkills` in `local.nix` lists the local skills that also go to your
  accounts: `voice`, `marten-food-check` and the `hindepoint` list (a name without a folder in
  `local/skills/` is skipped). `nixcfg` stays laptop-only.
- `phoneBundles` in `local.nix` ships several phone skills as one upload,
  because each app takes one skill per zip. The `hindepoint` bundle is the
  `hindepoint` skill with a new description, plus each role skill's
  `SKILL.md` as `roles/<skill>.md`, so one upload per app covers all six. The
  laptops still get six separate skills. A role skill in a bundle must hold
  only a `SKILL.md`; the switch stops otherwise.
- Every switch builds `~/.local/share/skill-uploads/<skill>.zip` (the zip's
  root is the skill's folder, as all three apps expect) and a version for each
  skill or bundle, which changes only when a file in it changes.
- Until `local/uploads.tsv` has that version for each app (`claude`,
  `chatgpt`, `gemini`), the switch ends with a warning like
  `paul profile: Skill voice (version …) isn't uploaded to chatgpt, gemini yet`.
  Both machines read the same committed file, so one upload clears it on both.

After changing phone skills (or a flake update) and switching:

```fish
skillpush                    # each phone skill, and which apps have its current version
skillpush --all              # empties ~/Downloads/skill-uploads/, copies in every zip an app
                             # still needs, lists the apps for each, and opens the folder
# upload them: claude.ai > Customize > Skills > + > Upload a skill
#              chatgpt.com > Plugins > Skills > + > Upload from computer
#              gemini.google.com > Customize > Skills > Upload
# (if an app says the skill exists, delete the old one there first)
skillpush --done-all         # records them all; or: skillpush --done-all claude gemini, for some apps only
cd ~/.nixcfg && git add modules/ai/local/uploads.tsv && gcm "chore(ai): record phone skill uploads" && git push
```

For one skill only: `skillpush voice`, then `skillpush --done voice [app...]`.

Upload from the web or desktop apps; the phone apps pick the skill up from
your account. In ChatGPT, call it with `@voice` in the Work tab. On the Mac,
`skillpush` also compares the copy Claude Code syncs from your claude.ai
account (`~/.claude/skills/synced/`), so Claude's side is checked for real;
ChatGPT and Gemini can't be read back, so for them `uploads.tsv` is your word.

To add a phone skill, add its name to `phoneSkills`; to drop one, remove the
name and its rows in `uploads.tsv` (delete it in the apps by hand). To bundle
skills, add an entry to `phoneBundles` (its first skill leads), drop the
members' own rows in `uploads.tsv`, and delete the members' old copies in the
apps once the bundle is uploaded.

## Marten food check

`local/skills/marten-food-check/` checks feeding suitability and accidental
ingestion separately. It prioritizes canine toxicity and current veterinary
instructions, treats historical serum panel flags as precautions rather than
confirmed allergies, and handles simulations without recording incidents.
`REGRESSION.md` contains the acceptance tests.

Keep Marten's profile outside nixcfg and the Nix store, at
`~/.local/share/marten-food-check/profile.md` on each laptop. Copy or sync it
privately; don't commit it. The old panel was public in Git history: removing
it here does not erase earlier commits. Without the profile, the skill gives
general dog guidance and states that Marten-specific compatibility is unknown.

It is also a phone skill: after changing the skill and switching, run
`skillpush marten-food-check` and upload that zip (see "Your skills on your
phone"). Supply the private `profile.md` as a private project or chat
attachment in each app. Alternatively, for a personal account-only copy,
include `profile.md` in the skill folder before zipping it outside the repo.
Never upload this personalized copy to a shared workspace or public library.
The built zip excludes the profile. `uploads.tsv` records the built skill
version, not the separately maintained profile. An account copy with an extra
private file will differ from the built copy in `skillpush` and `aiaudit`;
check the instructions and profile separately rather than treating that
comparison as a match. Run the regression cases before recording uploads.

## Hindepoint role skills

`local/skills/hindepoint*/` are skills for Paul's company, Hindepoint. Each
one is a role, used as a lens on Hindepoint work:

| Skill | Use it for |
|---|---|
| `hindepoint` | Finding the right source, choosing the procedure, what to do when a source is missing, what always needs Paul, and checking the result; every role applies it first |
| `hindepoint-ceo` | Priorities across units, decision memos, the weekly review |
| `hindepoint-cmo` | Positioning, website copy, brand use, campaign plans |
| `hindepoint-cro` | Leads, discovery calls, proposals and contracts, follow-up drafts |
| `hindepoint-product-management` | Solutions app discovery, validation, requirements, roadmaps |
| `hindepoint-consulting` | Ops Audit, interviews, scope, onboarding, delivery and forecast, changes, releases, billing drafts, closure |
| `hindepoint-opportunity` | Grading new app, product, GTM and monetisation ideas, and the Opportunity roadmap on the Hindepoint project page |

The roles don't call each other or run on their own. When work belongs to
another role, the skill ends with a written handoff for Paul to pick up. Every
role drafts and prepares; Paul approves anything that spends, sends, publishes
or commits.

These files are public on the GitHub mirror, so they hold rules and pointers
only. Prices, clients, plans, decisions, scoring weights, brand specifications
and operating procedures stay in Notion and Google Drive, and the skills read
them there by title. So a business change is made once, in its document, and
needs no patch. Patch a skill only when a way of working, a way of finding
sources, a platform or a safeguard changes. Every description starts with "Hindepoint" so
the skills only load for Hindepoint work; check `aiaudit`'s context budget
after adding more roles.

They are phone skills (the `hindepoint` list in `local.nix`), so they also
go to the Claude, ChatGPT and Gemini apps, where the Hindepoint project work
happens. They go up as one bundled `hindepoint` skill (the `hindepoint` entry
in `phoneBundles`), with the roles as files in `roles/`. After changing any of
them and switching, run `skillpush --all`, upload `hindepoint.zip`, then
`skillpush --done-all` (see "Your skills on your phone").

The plan, with the later roles and what brings each one in, is in Google
Drive: 00 — AI & Knowledge Systems / 04 — Agents & Skills.

## Undo

- Before committing: `git restore <file>` (or `git rm -r --cached` plus delete
  for a new file), then `nixSwitch`.
- After committing: `git revert HEAD && git push`, then `nixSwitch`.
- A bad switch: `sudo nixos-rebuild switch --rollback` (x1) or
  `sudo darwin-rebuild switch --rollback` (Mac).

You can also ask Claude Code or Codex to "add the X MCP server / skill / plugin to nixcfg":
it drafts the patch following this page. On either machine, the shared `nixcfg` skill
(`local/skills/nixcfg/SKILL.md`) gives the agent the house rules: it works in a clone in
`/tmp`, writes patch files to `~/Downloads/`, and never edits `~/.nixcfg`, switches,
commits or pushes. Update that skill when a rule here changes.
