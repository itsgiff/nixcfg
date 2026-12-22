# nixcfg

Declarative Nix configuration for my two machines, built from one flake with Home Manager and shared modules.

| Host | Machine | System | Platform |
|---|---|---|---|
| `x1` | Lenovo ThinkPad X1 Carbon Gen 11 | NixOS 26.11, GNOME | `x86_64-linux` |
| `macbook` | MacBook | nix-darwin 26.11 on Determinate Nix | `aarch64-darwin` |

User `paul` on both, with fish as the login shell.

## Repository

- **origin is Gitea** on the home network: `gitea:paul/nixcfg.git`. The `gitea` SSH alias is defined in `modules/ssh.nix`. Connect the VPN before pulling or pushing from outside the home network.
- **GitHub (`itsgiff/nixcfg`) is a public, read-only mirror.** Gitea pushes every commit to it within seconds. Don't push to GitHub directly.
- The local clone lives at `~/.nixcfg` on both machines.

## Structure

```
~/.nixcfg/
├── flake.nix                     # Inputs and the two system outputs
├── flake.lock                    # Pinned input revisions
├── ROADMAP.md                    # What's next, by track; status lives in Notion
├── hosts/
│   ├── x1/
│   │   ├── configuration.nix     # NixOS system config
│   │   ├── hardware-configuration.nix
│   │   ├── home.nix              # x1-only Home Manager: web-app launchers, Files bookmarks, default apps, Yogurt update check
│   │   ├── gnome.nix             # GNOME settings (dconf): dash, power, keyboard, touchpad, extensions
│   │   ├── wallpaper.jpg         # Desktop and lock-screen wallpaper (used by gnome.nix)
│   │   ├── artcraft.nix          # ArtCraft Studio, packaged from its release AppImage
│   │   ├── artcraft-launcher.nix # ArtCraft Launcher (installs the Craft apps), packaged from its release AppImage
│   │   ├── craft-anything.nix    # Craft Anything app and CLI, packaged from its release AppImage
│   │   ├── yogurt.nix            # Yogurt meeting notes, packaged from its release AppImage
│   │   └── icons/                # Launcher icons: clarify.png, gemini.svg, notion.png, perplexity.svg, whatsapp.svg
│   └── macbook/
│       ├── configuration.nix     # nix-darwin system config
│       └── home.nix              # Mac-only Home Manager (python3, nodejs)
├── modules/
│   ├── ai/                       # AI clients, shared by both hosts (see modules/ai/README.md):
│   │   ├── claude-code.nix       #   Claude Code package, user settings and plugins
│   │   ├── mcp.nix               #   MCP servers for Claude Code (NixOS option search, Playwright browser, Craft Anything)
│   │   ├── herdr.nix             #   Herdr, a terminal multiplexer for coding agents, and its settings
│   │   ├── skills.nix            #   Skills from other repos, for Claude Code and Codex; checks all skills
│   │   ├── local.nix             #   Your own standing instructions, skills, agents and slash commands, from local/; phone skill zips
│   │   ├── skillpush.sh          #   skillpush: upload zips for phone skills and the record of uploads
│   │   ├── local/                #   AGENTS.md, skills/<name>/SKILL.md, agents/<name>.md, commands/<name>.md
│   │   │   ├── AGENTS.md         #     Standing instructions for every session: ~/.claude/CLAUDE.md and ~/.codex/AGENTS.md
│   │   │   ├── uploads.tsv       #     Which version of each phone skill is uploaded to Claude, ChatGPT and Gemini
│   │   │   └── skills/
│   │   │       ├── hindepoint*/  #     Hindepoint role skills: house rules plus CEO, CMO, CRO, product management, consulting, opportunity review
│   │   │       ├── nixcfg/       #     House rules for agents working on this repo (patches only, checks, gotchas)
│   │   │       └── voice/        #     Paul's writing voice: core rules plus offers, letters, career, texts (samples stay private in ~/.voice)
│   │   └── README.md             #   How to add or remove MCP servers, skills, plugins, agents and commands
│   ├── darwin/                   # macOS system modules (see modules/darwin/README.md)
│   │   ├── defaults.nix          #   System Settings: Dock, Finder, keyboard, trackpad
│   │   ├── desktop.nix           #   Environment variables
│   │   └── homebrew.nix          #   Homebrew brews, casks, App Store apps, PATH
│   ├── nixos/
│   │   ├── nfs.nix               # NFS automounts from the Synology (10.10.1.50)
│   │   └── backup.nix            # x1: daily restic backup of keys, sign-ins and your files to the Synology
│   ├── fastfetch.nix             # Home Manager modules, shared by both hosts:
│   ├── fish.nix                  #   fish settings and the nix* aliases
│   ├── git.nix                   #   git identity, aliases and settings
│   ├── ssh.nix                   #   SSH client hosts (machines these laptops connect to)
│   └── vscode.nix                #   VS Code extensions and settings
├── scripts/
│   ├── nixinit.sh                # Bootstrap for a new machine (see scripts/README.md)
│   ├── mac-audit.sh              # Mac: list apps and settings nixcfg doesn't declare yet
│   ├── defaults-watch.sh         # Mac: find the defaults key a settings toggle writes
│   ├── x1-audit.sh               # x1: list GNOME settings, apps and dotfiles nixcfg doesn't declare yet
│   ├── ai-audit.sh               # Both: list AI clients, their config folders, MCP servers, skills and context budget
│   ├── restore-check.sh          # Both: check SSH keys, ~/.voice and backups a restore would need
│   └── README.md
└── users/paul/
    ├── home.nix                  # Shared Home Manager config; imports hosts/<host>/home.nix
    └── fish.nix                  # User aliases and the fullUpdate, prefwatch, macaudit, x1audit, aiaudit and restorecheck functions
```

## How it fits together

- **Inputs:** nixpkgs `nixos-26.11`, home-manager `release-26.11`, nix-darwin `nix-darwin-26.11`, `claude-code-nix` (Claude Code on both machines, installed by `modules/ai/claude-code.nix`), the Claude Code plugin sources `claude-plugins-official`, `knowledge-work-plugins`, `superpowers` and `codex-plugin-cc`, the skill sources `emilkowalski-skills`, `founder-skill`, `vercel-skills`, `nix-skills`, `mattpocock-skills` and `openai-skills` (plain sources, `flake = false`), `claude-desktop` (Claude Desktop on the x1), `codex-desktop` (the ChatGPT app with Codex on the x1) and `antigravity-nix` (Google Antigravity on the x1).
- **Outputs:** `nixosConfigurations.x1` and `darwinConfigurations.macbook`.
- **Home Manager is integrated**, not standalone. It runs as part of every system switch (`useGlobalPkgs`, `useUserPackages`). There is no `home-manager` command and no `homeConfigurations` output; rollbacks go through system generations.
- User packages land in `/etc/profiles/per-user/paul/bin`.
- `users/paul/home.nix` imports `hosts/<hostname>/home.nix` through the `hostname` special argument, so per-machine user settings live next to that machine's system config.
- **AI tools:** Claude Code, the Codex CLI and Herdr (a terminal multiplexer for running several agents at once) are installed through `modules/ai/`. Claude Code and Codex get the same MCP servers from `modules/ai/mcp.nix`, including a browser they can drive (the Playwright MCP server from nixpkgs with its own Chromium); for Codex they're merged into its writable `~/.codex/config.toml`. To add or remove an MCP server, skill, plugin, agent or slash command, follow `modules/ai/README.md`. Account-level skills, connectors and ChatGPT plugins stay in the apps; your own phone skills (`voice`, `marten-food-check` and the `hindepoint` role skills, which go up as one bundled `hindepoint` skill) are uploaded to them from zips nixcfg builds, and a switch warns until each upload is recorded.
- If Home Manager finds an unmanaged file where it wants to write one (for example an old `~/.ssh/config`), it renames the old file to `<name>.hm-bak` instead of failing the switch. Look for `*.hm-bak` files after a switch that takes over a new file.

## Daily use

The fish aliases are defined in `modules/fish.nix` and `users/paul/fish.nix`, and work the same on both machines.

| Command | What it does |
|---|---|
| `nixSwitch` | Rebuild and switch this machine from `~/.nixcfg` (system and Home Manager) |
| `nixFlakeUpdate` | Update all flake inputs (`nix flake update`) without switching |
| `nixUpgrade` | Update all inputs, then switch (no commit) |
| `fullUpdate` | Pull (and `git pull --ff-only` in `~/.voice` if it's cloned), update all inputs, switch, then commit and push `flake.lock` as `chore(flake): update inputs on <host>`; on the Mac, then `brewup`. Needs a clean tree; first waits until the internet and origin are reachable (asks you to get online or connect the VPN); commits nothing if the switch fails |
| `nixClean` | Delete generations older than 2 days and collect garbage |
| `git pull` / `git up` | Sync with Gitea (both rebase) |
| `gcm "<type>(<scope>): <msg>"` | Commit with a conventional-commit message (`cmf` shows the format) |
| `brewup` | Mac: update and upgrade Homebrew packages (switches never do this) |
| `prefwatch` | Mac: run before and after changing one setting; prints the Nix line for it |
| `macaudit` / `x1audit` | List what this machine has that nixcfg doesn't declare yet (see `scripts/README.md`) |
| `skillpush` | Show which phone skills (`voice`, `marten-food-check`, the `hindepoint` bundle) are out of date in the Claude, ChatGPT and Gemini apps; `skillpush --all` gives you every zip still to upload, `skillpush --done-all` records them all (`skillpush <skill>` and `--done <skill>` do one; see `modules/ai/README.md`) |
| `aiaudit` | List AI clients (Claude Code, Codex, Claude Desktop, ChatGPT, Perplexity, …), their config and every skill on this machine, and the context the loaded skills cost each session |
| `restorecheck` | Check what a restore would need that nixcfg can't rebuild: the SSH keys `modules/ssh.nix` names, `~/.voice`, unpushed work, and the x1's restic backup |

### Making a change

When Claude Code or Codex prepares a nixcfg change on either machine, the shared
`nixcfg` skill has it work in a temporary clone and give you a patch in
`~/Downloads` to apply and switch yourself.

Pick the work from `ROADMAP.md`, and add new ideas there as a Later line.

1. `git pull`
2. Edit one thing.
3. `nixSwitch` and check the result.
4. `gcm "…"` (it stages edits to tracked files itself; `git add` new files first), then `git push`.
5. On the other machine: `git pull`, then `nixSwitch` if the change applies to it.

Keep it to one change per rebuild, so a failure points at a single cause. Update inputs (`nixFlakeUpdate`) as a commit of their own, so they're easy to roll back.

For a change that should alter nothing, build without switching and compare:

```bash
nixos-rebuild build --flake .#x1 && nix store diff-closures /run/current-system ./result
darwin-rebuild build --flake .#macbook && nix store diff-closures /run/current-system ./result
```

No output means the system is unchanged.

### Rolling back

- **NixOS:** pick an older generation in the boot menu, or `sudo nixos-rebuild switch --rollback`.
- **nix-darwin:** `sudo darwin-rebuild switch --rollback`.
- **Git:** `git restore <file>` before committing, `git revert <hash>` after.

## x1 notes

- **Backups:** `modules/nixos/backup.nix` runs restic every day. It backs up the files nixcfg can't rebuild (`~/.ssh`, `~/.gnupg`, `~/.config/gh`, `~/.terraform.d`, the GNOME keyring, `~/Documents`, `~/src` and the WireGuard tunnel in `/etc/NetworkManager`) to `/mnt/backups/x1/restic` on the Synology. The password lives in `/etc/restic/password`, outside the repo, with a copy in Bitwarden; without it the backup can't be read. Runs need the home network or the VPN; a missed day is retried the next day. `sudo restic-x1 snapshots` lists backups, and `sudo restic-x1 restore latest --target /tmp/restore --include /home/paul/.ssh` brings files back.
- **GNOME settings are declared** in `hosts/x1/gnome.nix`. A setting changed by hand in GNOME is put back on the next switch, so change it there instead. To find the key a toggle writes, run `dconf watch /`, change it, and read the printed key.
- **Default apps** (`xdg.mimeApps`) and **Files sidebar bookmarks** are declared in `hosts/x1/home.nix`; GNOME Settings and Files can't change them any more.
- **Yogurt** isn't in nixpkgs, so `hosts/x1/yogurt.nix` wraps its release AppImage. To update it, bump `version`, set `hash = lib.fakeHash`, build, and copy the real hash from the error. A weekly user timer (Monday mornings, `yogurt-update-check` in `hosts/x1/home.nix`) sends a GNOME notification when GitHub has a newer release; run it by hand with `systemctl --user start yogurt-update-check`.
- **ArtCraft Studio** isn't in nixpkgs either, so `hosts/x1/artcraft.nix` wraps its release AppImage the same way (command `artcraft`); the Mac gets the same app from the `artcraft` cask. Update it like Yogurt: bump `version`, set `hash = lib.fakeHash`, build, and copy the real hash from the error. There's no update check for it.
- **ArtCraft Launcher** is wrapped the same way in `hosts/x1/artcraft-launcher.nix` (command `artcraft-launcher`; the Mac has the `artcraft-launcher` cask) and is updated the same way, since the Nix copy can't update itself. It installs and updates the Craft apps (DeckCraft, PDFCraft, PhotoCraft, WordCraft) itself, outside nixcfg, as AppImages in `~/Applications` with menu entries in `~/.local/share/applications`. `programs.appimage` (binfmt) in `hosts/x1/configuration.nix` lets NixOS run them. It finds the Nix `artcraft` and leaves Studio alone.
- **Craft Anything** is wrapped the same way in `hosts/x1/craft-anything.nix`: the app is `craft-anything` and the CLI and MCP server `craft-anything-cli` (the AppImage's `--cli` switch). The Mac gets both from the `craft-anything` cask, which links `craft-anything-cli` into Homebrew's bin. Update the x1 copy like Yogurt; the cask updates itself (`auto_updates`), so `brewup` leaves it alone. Don't also install it from the ArtCraft Launcher (two copies, two menu entries), and don't run `craft-anything-cli setup`: it edits `~/.codex/config.toml` and the other agent configs that `modules/ai` declares.
- Clarify, Gemini, Notion, Perplexity and WhatsApp run as Chrome `--app` windows with their own launchers and dock icons. Clarify's desktop app (bot-free call recording) is Mac and Windows only, so the x1 gets the web app and the Mac the `clarify` cask. Apps added with Chrome's "Install as app" stay managed by Chrome sync.
- ChatGPT (with Codex) is OpenAI's Linux app, packaged by the `codex-desktop` input (`programs.codexDesktopLinux`; command `codex-desktop`). `hosts/x1/home.nix` renames its launcher from "ChatGPT Community" to "ChatGPT" and gives it the icon from OpenAI's own .deb, like the Mac app.
- Antigravity is Google's 2.x agent app, the same app as the Mac's `antigravity` cask, packaged by the `antigravity-nix` input (`google-antigravity`; command `antigravity`). A bot bumps the input several times a week, so `fullUpdate` keeps it current; its built-in updater can't change the Nix store. Its browser agent drives the x1's Google Chrome with your Chrome profile. The Antigravity IDE (the Mac's separate `antigravity-ide` cask) isn't installed on either machine.
- Claude Code sign-in links go to `claude-cli-url-handler.desktop` (declared in `hosts/x1/home.nix`, rebuilt on every switch), not to the `claude-code-url-handler.desktop` Claude Code writes itself.
- The dash pins Google Chrome only, like the Mac Dock. Anything pinned by hand is removed on the next switch.
- New GNOME extensions only show up after a log out and back in; do that before `gnome-extensions enable`.

## macOS notes

- **Nix and Homebrew coexist.** Nix provides the system, the Home Manager environment and some CLI tools. Homebrew (`modules/darwin/homebrew.nix`) provides GUI apps (casks), Mac App Store apps and most CLI tools.
- **PATH order:** Nix profiles, then Homebrew, then macOS. `which -a <cmd>` shows every copy; the first one wins.
- **Homebrew `cleanup = "check"`:** a switch never removes anything, but it stops and lists any Homebrew package that isn't declared in `homebrew.nix`. Declare it or uninstall it, then switch again.
- Switches never update or upgrade Homebrew packages; run `brewup` when you want that.
- **The Dock pins Google Chrome only** (`persistent-apps` in `modules/darwin/defaults.nix`). Anything pinned by hand is removed on the next switch.
- **VS Code** comes from Home Manager (`modules/vscode.nix`), not Homebrew. Its app is copied, not linked, into `~/Applications/Home Manager Apps` (`hosts/macbook/home.nix`), so Spotlight finds it. A switch may ask to give your terminal App Management permission (System Settings > Privacy & Security > App Management).
- **Claude Code sign-in links** open `~/Applications/Claude Code URL Handler.app`, which Claude Code creates but doesn't update when it's upgraded. Every switch points it at the installed Claude Code (`modules/ai/claude-code.nix`).
- Before changing a setting in System Settings or an app, run `prefwatch`, change one thing, then run `prefwatch` again to get the Nix line to declare it.

## Bootstrap a new machine

```bash
curl -L https://raw.githubusercontent.com/itsgiff/nixcfg/main/scripts/nixinit.sh | bash
```

The script accepts only `x1` or `macbook` as the hostname. On NixOS it clones the repo and applies the flake; on macOS it clones the repo and stops, because Determinate Nix and nix-darwin have to be installed first. See `scripts/README.md`.

### Restoring what nixcfg can't rebuild

nixcfg rebuilds the system, but some files live outside the repo and come back from elsewhere:

| What | Where it comes back from |
|---|---|
| SSH keys (`~/.ssh/admin`, `infra`, `personal`, `services`) | x1: the Synology's `data/ssh-keys` (`nixinit.sh` offers to copy them) or restic; both: Bitwarden |
| `~/.voice` | Gitea (`nixinit.sh` clones it once the keys are in place) |
| GPG, sign-ins, GNOME keyring, WireGuard, `~/Documents`, `~/src` | x1: `sudo restic-x1 restore latest --target /` after putting `/etc/restic/password` back from Bitwarden |
| App state (`~/.claude.json`, `~/.codex`, sessions) | Sign in again |

Run `restorecheck` afterwards (and now and then) to see what's still missing. Bitwarden holds the copy that works when the Synology can't be reached: the SSH keys, the WireGuard config and the restic password.

## Leave alone

`system.stateVersion` (`"23.05"` on the x1, `4` on the Mac) and `home.stateVersion` (`"24.11"`) look out of date but are correct. They record the release each machine was first installed with, so state migrations stay compatible. Never bump them to match the current release.

## License

This configuration is released under the MIT License.
