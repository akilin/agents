---
name: implement-spec
description: "Implement the result of /to-spec and /to-tickets in code."
disable-model-invocation: true
---

You have been provided a spec. This spec should have tickets associated with it, describing how to implement the spec.

The issue tracker should have been provided to you. If not, tell the user to run `/setup-akilin-skills`.

The goal is the entire spec implemented on a single **integration branch**, with every ticket resolved the way the issue tracker closes work.

The tickets are not a list of steps. They are a **task graph** with blocking relationships between them. This means there is always a **frontier** of tickets which are ready to be grabbed.

Delegate all hands-on work, including debugging, to subagents, each started with a fresh context window.

Communication to and from subagents should be sparse. Communicate primarily through **context pointers**: to the spec, tickets, research notes, and previous commits. Don't duplicate information already available via pointers.

**Implementer subagents** should be run in the background where possible for maximum concurrency.

## Steps

1. Read the spec and tickets to understand the task graph.

2. (optional) Use an **exploration subagent** to conduct any exploration required by the tickets - relevant codebase files or external documentation. Ensure the exploration subagent can save files - it should save its markdown notes in a directory outside the repo, accessible by all future subagents. This lets **implementer subagents** focus on implementation rather than exploration.

3. Create the integration branch. If the spec and tickets are uncommitted files in the repo, commit them to it first. If the issue tracker closes work through PRs, or the user asks for one, open a draft PR after the first merge in step 5 (a branch with no commits ahead of main can't open one), marked as closing the spec and tickets.

4. Use a fresh **implementer subagent** for each ticket, each in its own worktree on its own branch. Each implementer subagent:
   - confirms its worktree is based on the integration branch before starting, and resets onto it if not;
   - reads its ticket and the spec, then calls the Skill tool with `tdd` to build the ticket, and commits;
   - merges the integration branch tip into its own branch before reporting done. If the merge brought in changes, it reruns the tests and fixes what broke.

5. Once an **implementer subagent** completes, merge its work to the integration branch with a **merger subagent**.

6. If this changes the **frontier** of available tickets, kick off more **implementer subagents** to work on the new tickets. This allows for maximum concurrency.

7. Once all tickets are complete, finish the integration branch with these steps. `<base>` is the branch the integration branch was created from.
   1. Call the Skill tool with `apply-coding-taste`, scope `<base>...HEAD`. Pass the spec reference (file path, GitHub issue #, URL).
   2. Call the Skill tool with `code-review`, fixed point `<base>`, passing the same reference.
   3. Note the `HEAD` SHA. Fix all issues raised by the code review in a single fresh **implementer subagent**, which commits the fixes.
   4. If step 3 made commits, call the Skill tool with `apply-coding-taste` again, scope `<noted SHA>...HEAD`, so that it covers only the fixes from previous step. Pass the same reference.
   5. Run the full test suite one more time. If a test fails, a fresh **implementer subagent** fixes the cause and commits. If a part of the suite can't run, say so in your final report.

   If a pass of `apply-coding-taste` ends with an outcome other than `done`, such as `format failed`, stop too. Don't fix what it reports, and don't run it again. The user decides.

8. If a draft PR exists, rewrite its body (keeping the closing references), comment the code review's reports on it and mark it ready for review. Otherwise, resolve each ticket the way the issue tracker closes work, and report the integration branch.

9. Clean up all **implementer subagent** worktrees.
