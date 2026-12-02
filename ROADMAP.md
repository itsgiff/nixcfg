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

- [Core] Flake update unblocked once vscode builds on nixos-26.05 — both (46, waiting)
- [Hosts] x1 audit review: launchers, dconf keys, unmanaged folders — x1 (88)
- [AI] Founder, ponytail and design-md skills — both (92)
- [AI] Codex CLI on both machines — both (93)
- [AI] Voice skill with private samples in ~/.voice — both (95)
- [AI] Starter skills: home-manager, nix-darwin, nix-language, writing-for-agents, grilling, handoff, security-best-practices — both
- [Docs] Roadmap in git and Notion — both

Now is over the limit of 3. Close or move tasks back to Next before
starting anything new.

## Next

- [Hosts] x1 catch-up: pull and switch the Nov 29 – Dec 2 AI changes — x1 (Dec 9)
- [AI] skilldiff: read upstream skill changes after a flake update — both
- [Resilience] Restore plan: x1 restic and Mac Time Machine to the Synology; nixinit restores SSH keys and ~/.voice — both
- [Core] Move to the 26.11 releases once they're stable — both

## Later

- [AI] research skill (mattpocock/skills): primary-source research saved as Markdown — both
- [AI] second-opinion skill (Trail of Bits), as-is: Codex reviews a diff; waits for a pinned Codex newer than 0.92 — both
- [AI] Anthropic document skills (pdf, docx, xlsx, pptx) with their Python and LibreOffice dependencies — both
- [Resilience] Off-site copy: Synology Hyper Backup to the second Synology (outside the repo)

## Parked

- Herdr (agent terminal multiplexer): back when nixpkgs and Home Manager 26.11 ship it, or several agents run at once
- skillshare: skipped; `modules/ai` stays the only skill manager
- agent-browser: the Playwright MCP server covers it
