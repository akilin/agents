---
name: code-review
description: "Review the changes since a fixed point (commit, branch, tag, or merge-base) along three axes: Standards (does the code follow this repo's documented coding standards?), Spec (does the code match what the originating issue/spec asked for?) and Tests (would the tests fail if the behavior broke, and are they at the right level?). Runs the reviews in parallel sub-agents and reports them side by side. Use when the user wants to review a branch, a PR, work-in-progress changes, or asks to \"review since X\"."
---

Three-axis review of the changes since a fixed point the user supplies, including uncommitted work:

- **Standards**: does the code conform to this repo's documented coding standards?
- **Spec**: does the code faithfully implement the originating issue / spec?
- **Tests**: does each behavior have a test that fails when the behavior breaks, at the lowest level that can verify it?

The axes run as **parallel sub-agents** so they don't pollute each other's context, then this skill aggregates their findings. Start every sub-agent with a fresh context window.

The issue tracker should have been provided to you. If not, tell the user to run `/setup-akilin-skills`.

## Process

### 1. Pin the fixed point

Whatever the user said is the fixed point (a commit SHA, branch name, tag, `main`, `HEAD~5`, etc.). If they didn't specify one, ask for it.

The changes are `git diff --merge-base <fixed-point>` (committed, staged and unstaged) plus the untracked files, listed with `git ls-files --others --exclude-standard` from the repo root. List the commits with `git log <fixed-point>..HEAD --oneline`.

Before going further, confirm the fixed point resolves (`git rev-parse <fixed-point>`) and there are changes to review. A bad ref or an empty change set should fail here, not inside the parallel sub-agents.

### 2. Identify the spec source

Look for the originating spec, in this order:

1. A ticket or spec the user or calling skill passed (a path or an issue reference).
2. Issue references in the commit messages (`#123`, `Closes #45`, GitLab `!67`, etc.), fetched via the workflow in the tracker doc.
3. A spec file under `docs/`, `specs/`, or `.scratch/` matching the branch name or feature.
4. If nothing is found, ask the user where the spec is. If they say there isn't one, the **Spec** sub-agent will skip and report "no spec available".

If the source is a ticket, fetch it (and its spec, if any). The ticket sets the scope of the review, and the spec is context. Give both to the Spec and Tests sub-agents, with this line: "Review against the ticket. Read the spec only for context. Do not report other tickets' requirements as missing."

If the source is a spec, review against the whole spec.

### 3. Identify the standards sources

Search the repo for every file that documents how code should be written. When `CODING_STANDARDS.md` or `CONTRIBUTING.md` exists, it must be on the list.

`CODING_STANDARDS.md` can point to rule files with a `paths` header. Don't read these files or put them on the list. The sub-agents follow the pointer.

On top of whatever the repo documents, the Standards axis always carries the **smell baseline** below: a fixed set of Fowler code smells (_Refactoring_, ch.3) that applies even when a repo documents nothing. Two rules bind it:

- **The repo overrides.** A documented repo standard always wins; where it endorses something the baseline would flag, suppress the smell.
- **Always a judgement call.** Each smell is a labelled heuristic ("possible Feature Envy"), never a hard violation. Like any standard here, skip anything tooling already enforces.

Each smell reads *what it is* → *how to fix*; match it against the diff:

- **Mysterious Name**: a function, variable, or type whose name doesn't reveal what it does or holds. → rename it; if no honest name comes, the design's murky.
- **Duplicated Code**: the same logic shape appears in more than one hunk or file in the change. → extract the shared shape, call it from both.
- **Feature Envy**: a method that reaches into another object's data more than its own. → move the method onto the data it envies.
- **Data Clumps**: the same few fields or params keep travelling together (a type wanting to be born). → bundle them into one type, pass that.
- **Primitive Obsession**: a primitive or string standing in for a domain concept that deserves its own type. → give the concept its own small type.
- **Repeated Switches**: the same `switch`/`if`-cascade on the same type recurs across the change. → replace with polymorphism, or one map both sites share.
- **Shotgun Surgery**: one logical change forces scattered edits across many files in the diff. → gather what changes together into one module.
- **Divergent Change**: one file or module is edited for several unrelated reasons. → split so each module changes for one reason.
- **Speculative Generality**: abstraction, parameters, or hooks added for needs the spec doesn't have. → delete it; inline back until a real need shows.
- **Message Chains**: long `a.b().c().d()` navigation the caller shouldn't depend on. → hide the walk behind one method on the first object.
- **Middle Man**: a class or function that mostly just delegates onward. → cut it, call the real target direct.
- **Refused Bequest**: a subclass or implementer that ignores or overrides most of what it inherits. → drop the inheritance, use composition.

### 4. Spawn the sub-agents in parallel

Issue all sub-agent calls together, in the foreground, and aggregate the reports they return.

**Standards sub-agent prompt** should include:

- Both commands (the diff and the untracked files) and the commit list.
- The list of standards-source files you found in step 3, **plus the smell baseline from step 3** pasted in full (the sub-agent has no other access to it).
- If `CODING_STANDARDS.md` is on the list, this line: "Read `CODING_STANDARDS.md`. If it points to files with a `paths` header, first read only the header of each file, for example with `head -n 5`. Then read the files whose `paths` match the changed files. They are documented standards too."
- The brief: "Report, per file/hunk where relevant, (a) every place the diff violates a documented standard: cite the standard (file + the rule); (b) any baseline smell you spot: name it and quote the hunk. Distinguish hard violations from judgement calls: documented-standard breaches can be hard, but baseline smells are always judgement calls, and a documented repo standard overrides them. Skip anything tooling enforces. Skip testing rules, such as missing tests, test level, test naming, test helpers and assertions: the Tests axis covers them. Keep each finding to a line or two, and report every finding."

**Spec sub-agent prompt** should include:

- Both commands (the diff and the untracked files) and the commit list.
- The path or fetched contents of the spec.
- The brief: "Report: (a) requirements the spec asked for that are missing or partial; (b) behaviour in the diff that wasn't asked for (scope creep); (c) requirements that look implemented but where the implementation looks wrong. Quote the spec line for each finding; for scope creep, which has no spec line, quote the hunk instead. Keep each finding to a line or two, and report every finding."

If the spec is missing, skip the Spec sub-agent and note this in the final report.

**Tests sub-agent prompt** should include:

- Both commands (the diff and the untracked files) and the commit list.
- The path or fetched contents of the spec, if there is one.
- The paths of the standards-source files from step 3 that cover testing, if any. They override the skills below.
- If the repo has a `CODING_STANDARDS.md`, its path and the same line about it as for the Standards sub-agent. A rule file for production code can also hold testing rules.
- The instruction to load the testing skill for each stack in the diff before reviewing (e.g. `dotnet-testing` for C#, `frontend-testing` for React), and the files that skill tells it to read. If no testing skill fits the stack, load `tdd` and `test-data`.
- The brief: "Work through three questions. For (a) and (b), mutation is the main method. For each behavior that the spec or ticket names, and for each new test whose name claims a change, break the production code in the smallest way that should make a test fail: flip an initial state, widen a condition, drop a guard. Run the tests that cover it, then undo your edit. Undo it by hand, not with git, because the changes under review can be uncommitted. Leave the worktree as you found it. (a) **Missing tests**: list each behavior that the diff adds or changes, including the ones the spec names. For each, find the test that fails if the behavior breaks, also among existing tests outside the diff. If there is none, report it with the mutation that no test caught. Don't report what the testing rules say not to test, and don't ask for tests just to raise coverage. (b) **Tests that don't prove their name**: for each new or changed test, look for a plausible broken implementation that still passes it, including one that does nothing. If you find one, describe it. Typical causes: the asserted state was already there before the action, the assertion is weaker than the name, the expected value comes from production code, a test double returns a default. (c) **Wrong level**: check each new or changed test in both directions, and report the level it belongs at. *Too high*: an integration or E2E test to which none of the testing skill's reasons to use the real database, server or browser applies, e.g. an E2E test of a required-field error belongs in a component test. *Too low*: a test that fakes the very thing its name claims to check, e.g. a unit test with a mocked repository can't show that a query skips deleted users. Then report any other breach of the testing rules in new or changed tests: cite the rule. Also report duplication in new or changed tests: the same assertion or the same steps, written out by hand in several tests, that a named helper should hold. A finding under (a) or (b) needs the mutation that no test caught, or a concrete broken implementation that passes the tests. Drop any finding that is only a guess. Put gaps that the whole app shares and that lie outside the diff into one closing **Outside this diff** note, not into the findings. Quote the test name or the hunk for each finding. Keep each finding to a line or two, and report every finding."

If the diff changes no behavior and no tests (e.g. only docs, formatting or renames), skip the Tests sub-agent and note this in the final report.

### 5. Aggregate

Present the reports under `## Standards`, `## Spec` and `## Tests` headings, verbatim or lightly cleaned. Do **not** merge or rerank findings, because the axes are deliberately separate (see _Why three axes_).

End with a one-line summary: total findings per axis, and the worst issue _within each axis_ (if any). Don't pick a single winner across axes: that's the reranking the separation exists to prevent.

## Why three axes

A change can pass two axes and fail the third:

- Code that follows every standard but implements the wrong thing → **Standards pass, Spec fail.**
- Code that does exactly what the issue asked but breaks the project's conventions → **Spec pass, Standards fail.**
- Code that is correct today, with tests that stay green when it breaks → **Standards and Spec pass, Tests fail.**

Reporting them separately stops one axis from masking the others.
