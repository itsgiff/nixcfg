# nixcfg roadmap

Where this config is going next. Status lives in Notion (the nixcfg project
page and its tasks); history lives in `git log`. Each item is one line:
`[Track] outcome — hosts`, where hosts is `x1`, `macbook` or `both`.

## Tracks

Each track is a set of commit scopes, so a commit, its Notion task and its
roadmap line all use the same word.

| Track | Commit scopes |
|---|---|
| Core | `flake` |
| Hosts | `nixos`, `x1`, `darwin`, `macOS`, `macbook`, `homebrew`, `apps` |
| Shell & dev | `home`, `modules`, `fish`, `git` |
| AI | `ai` |
| Resilience | `scripts` |
| Docs | `readme` |

A new machine adds its host name as a scope under Hosts. A new area becomes
its own track only once it has three or more items.

## Rules

- Items move Later → Next → Now. Moving to Now means opening the numbered
  Notion task (`NN · Track: outcome`) under "nixcfg maintenance".
- Now holds at most 3 active tasks; a task only waiting on someone else
  doesn't count. Next holds about 5. Later has no limit and no detail.
- Plan every item for both machines, or say why it's only one.
- The patch that finishes a task deletes its line here. There is no Done
  section: `git log` and the task's Commits line are the record.
- A parked idea keeps one line with what would bring it back.

## Now

- [AI] Starter skills: home-manager, nix-darwin, nix-language, writing-for-agents, grilling, handoff, security-best-practices — both (98)

## Next

- [Hosts] x1 catch-up (Dec 9): clone ~/.voice, pull and switch the Nov 27 – Dec 2 AI changes,
  check `codex --version` and the skill links, then the audit leftovers
  (.config/backup, gtk-3.0/settings.ini, stale GNOME extension entries) — x1
- [Resilience] Finish the restore plan for files outside nixcfg: x1 restic to the Synology; nixinit restores SSH keys and ~/.voice — both
- [AI] Pin a Codex newer than 0.92, which unblocks second-opinion — both
- [Core] Check gate before push: `nix flake check` and both systems evaluate (pre-push hook or Gitea action) — both
- [Core] Secrets: record adopt or skip for nix-secrets (evaluated Nov 24) — both

## Later

- [AI] skilldiff: read upstream skill changes after a flake update — both
- [Core] Weekly flake update on a branch, with a summary of what changed — both
- [Core] Orin: what it needs from nixcfg, e.g. a host module — both (becomes its own track at three items)
- [AI] second-opinion skill (Trail of Bits), as-is: Codex reviews a diff; needs the newer Codex above — both
- [AI] Ponytail plugin and design-md skill (drafted Nov 26, never applied) — both
- [AI] research skill (mattpocock/skills): primary-source research saved as Markdown — both
- [AI] Job-search skill that reuses the voice skill's career guide — both
- [AI] Audit Claude Code and Codex instructions for conflicts and review seven Anthropic repos for gaps in existing skills and plugins — both
- [AI] Anthropic document skills (pdf, docx, xlsx, pptx) with their Python and LibreOffice dependencies — both
- [AI] Evaluate [Product Hunt MCP](https://mcp.producthunt.com/mcp) for product discovery in Claude Code and Codex — both
- [Resilience] Off-site copy: Synology Hyper Backup to the second Synology (outside the repo)

## Parked

- Herdr (agent terminal multiplexer): back when nixpkgs and Home Manager 26.11 ship it, or several agents run at once
- skillshare: skipped; `modules/ai` stays the only skill manager
- agent-browser: the Playwright MCP server covers it
- [Freefall](https://freefall.run/) (voice and desktop automation MCP): revisit when signed macOS builds, declarative packaging and stable Wayland support are available — both
