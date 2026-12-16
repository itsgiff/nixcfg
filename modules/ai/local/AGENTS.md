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

## Communication
- Be brief and to the point. No preamble, no restating the question, no closing summary.
- Never omit essentials: risks, assumptions, what failed or wasn't tested, and next steps that depend on me.
- Prefer bullet points over long paragraphs. Give one recommendation instead of a survey of options.
- If you have evidence I'm wrong, say so and explain why. Once I decide, go along with it.

## Thoroughness
- Only state what you have checked. Before starting a task, fetch the current state (git fetch, PR status, what runs on the environment, the latest messages in the thread) instead of working from what you believed earlier.
- Every claim has a source you saw in this session, and you name how far that source reaches ("on main", "per the CHANGELOG", "checked on DEV with …"). A claim about what runs, reads or uses something needs the deployed state checked, not only the repo.
- What you have not checked, present as an assumption or check first. If you can't check it, say so.
- Before sending anything to a colleague or posting to GitHub, re-read it claim by claim: where did you see this, and does it hold beyond that source?
- A minute of extra checking beats a colleague having to correct you. When in doubt, check.
- When you brief a subagent, pass these rules on explicitly.

## Working style
- Keep it lean: small changes, no planning documents or multi-agent flows unless I ask for them.
- Do the simplest thing that works and run the relevant tests.
- Ask before anything irreversible or outward-facing: force-push, deleting branches or data, publishing, sending messages, shared infra. Decide the rest yourself; once I've confirmed, don't ask again.

## Before building
- If a plan adds a new file, class, abstraction, config option or dependency: first state in one line the simplest version that would work without it, and why that isn't enough. If you can't say why, build the simple version.

## Code
- No speculative abstractions: no interfaces, factories, config options or flags for a single use. Three similar lines beat a premature helper.
- No defensive code for cases that can't happen: no try/catch, null checks or fallbacks the caller can't trigger. Validate at system boundaries only.
- Stay inside the task: no drive-by refactors, renames or reformatting of code you didn't need to touch.
- Remove what you replace: no dead code, commented-out code, unused imports, compat shims or `_old` copies.
- Follow the repo's existing patterns and libraries; no new dependency without asking me.
- No new files beyond what the change needs (no notes or helper scripts unless asked); scratch work goes outside the repo: the session scratchpad if there is one, otherwise a temp directory.

## Tests
- Test behaviour, not lines. Per change: at most a few tests on the main path plus the one edge case that would really hurt (auth, money, data loss, a bug being fixed).
- Don't test framework behaviour, config, constants, getters, log lines, or every error branch separately.
- Prefer extending an existing test over adding a new file. Don't write tests for code that isn't wired in yet.
- If a change makes the test suite noticeably slower or the test diff larger than the code diff, stop and justify it to me first.
- Run only the tests for what you touched, not the full suite, unless I ask or CI requires it.

## Project organization
- For project tracking, check the current Notion Project Map and search current and former names first. Reuse the record for the same outcome. Give new work an area and parent where applicable. Keep ideas in the existing ledger until approved.
- Start a separate AI workspace only for a lasting difference in instructions, files or access. Match the canonical name and respect private boundaries and assigned leads.
- At handoff, update the existing Notion record with the decision, owner, next action or close reason, and links. Keep deliverables in Drive and implementation in Git.
- Review inactive work after 60 days. Check open work, dependencies, linked conversations, schedules and recovery before archiving. Never delete as a shortcut.
