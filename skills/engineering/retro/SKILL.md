---
name: retro
description: "Conduct a retrospective on a coding session."
disable-model-invocation: true
---

The user has asked for a **retrospective**. You are suggesting improvements to the coding agent's **environment** to improve future runs.

## Steps

1. Read the primary sources for the session the user specifies. This may mean searching through session logs on this machine. If the user doesn't specify a session, default to the current one.

2. Look for candidates for improvement in these categories.

- **Navigation**: how easy was it for the agent to find the right files? Are there hidden dependencies between files? Would a **navigation pointer** make it easier? _Use when_ the session took a long time to find a piece of information.
- **Automated checks**: are there automated checks that could catch errors the agent made? Linting, typing, tests, filesystem linters? Read the repo's own check command first (its `package.json`/build-tool `lint`/`check` scripts, its CI workflow), so a check that already exists but sits unwired or silently broken is the finding, not a reinvention. A repo with no **guardrail** (no pre-commit hook and no CI job running its lint/typecheck/test command) is itself a finding: an un-linted repo is a standing missed opportunity, not a neutral default. _Use when_ the agent made a mistake an automated check could have caught, or the repo has no guardrail at all.
- **Coding standards**: should the **reviewer agent** be given a new rule to enforce? Should an existing rule be removed or clarified? Classify the violation first: a **mechanical** one (a fixed syntactic pattern, a banned API, an import shape, a file-location rule) gets a deterministic check, full stop: a custom rule in the repo's own linter, a new pre-commit hook, or a new CI job, whichever the repo's language and existing guardrail make cheapest. Default to building the check over writing the rule. Also state the rule upfront in the steering files when a fix after implementation would waste work that is already built on the mistake, or when the mistake is common and its check must stop the implementer. A check reports a mistake only after the agent makes it. Reserve a deferred prose rule for genuine **judgement calls** (cross-file consistency, "matches the surrounding style," anything no guardrail could ever substitute for). If the rule is only for this repo, propose it for `docs/coding-standards/` (see [Files](#files)). _Use when_ the reviewer agent failed to catch a mistake.
- **A rule in the wrong phase**: should a deferred rule become upfront, or an upfront check become deferred? Read the reports of the deferred passes: the rules that the approach pass applied, and the fixes and changed files per rule of the style pass. A deferred rule with large fixes is a candidate to become upfront. A rule that often stops the style pass with `format failed` is a candidate to become upfront, or to turn off. An upfront check that fails often is a candidate for a short upfront rule, or to become deferred. _Use when_ the session ran `apply-coding-taste`, or the same check failed several times.
- **Global AGENTS.md**: are there any steering instructions that should be moved to coding standards (or automated checks) instead? _Use when_ the AGENTS.md file is particularly large - in the repo OR the user's global scope.
- **Tool economy**: did the agent make expensive tool calls that could be streamlined? Is there any custom tooling (CLI's, MCP's) that is particularly token-inefficient? _Use when_ the agent made an expensive tool call.
- **No-ops**: look for instructions in steering files that don't modify the agent's behavior. _Use when_ the steering files are large and unwieldy.
- **Information access**: look for opportunities to increase the agent's access to information. Teeing dev server logs, readonly access to third-party services. _Use when_ a crucial piece of information was not available to the agent.

3. Present these candidates to the user, in order of severity.

## Reference

### Implementation vs Review

Remember that all work goes through two stages: implementation and review. The implementation agent has the most **context pressure**. They are responsible for exploration, writing code, and debugging failures.

The review agent has the least context pressure - it receives a diff, so no exploration needed. It often does not need to write code or debug.

This means that the review agent should be responsible for imposing coding standards, not the implementation agent.

### Files

You have access to several files in the repo:

- `CLAUDE.md`/`AGENTS.md`: these files are pushed to the context window of any agent working in this repo. They should be used incredibly sparingly, usually only for **navigation pointers** to other files.
- `docs/coding-standards/`: the deferred rules of this repo, one file per topic. The style pass of `apply-coding-taste` and `code-review` read them, and the implementation agent does not. Each file starts with the same `paths:` header as the files in `.claude/rules/`.
- `CODING_STANDARDS.md`: only a **navigation pointer** to that folder: "Read each file in `docs/coding-standards/` whose `paths` match the changed files." Propose it together with the first file in the folder.
- Docs: use docs as references files, pointed to by other files. Look for existing docs before writing new ones.
- Skills: use skills for docs (since their description goes into the agent's context window), or for user-invoked commands.

Remember, that you are writing instructions for the **next run** of the coding agent, not for the user. Adjust the writing style accordingly.
