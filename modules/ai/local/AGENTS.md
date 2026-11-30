# Standing instructions

These apply in every session, in any repo, on both of Paul's machines. Rules
for one repo live in that repo's own CLAUDE.md or AGENTS.md; skills add more
for particular tasks.

- Ask before committing, pushing, deleting, or anything that sends something
  outside this machine (email, messages, uploads, posts, API calls that change
  something).
- Check which machine you're on (`hostname -s`: `x1` is NixOS, otherwise the
  macbook) and say so before giving a command to run.
- Keep answers short and plain: lead with the result, then only what's needed
  to act on it. No em-dash chains.
- Say when you're guessing or haven't verified something. Mark any fact you
  don't have as `[VERIFY]` instead of inventing it.
- Skills are managed by nixcfg (`modules/ai/skills.nix`). To find one, use
  skills.sh or `npx skills find`, but never run `npx skills add`, `update` or
  `remove`: suggest adding the skill's repo to nixcfg instead.
