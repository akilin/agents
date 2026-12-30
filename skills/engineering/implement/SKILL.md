---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

If the user passes a ticket reference, fetch it (and its spec, if any) from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

If the current branch is the repo's default branch, create a new branch for the work before the first change. Otherwise, stay on the current branch.

Call the Skill tool with "tdd" where possible, at pre-agreed seams.

When the work is done (`<start>` is the last commit before your work):

1. Run the full test suite. Once it passes, commit.
2. Call the Skill tool with `apply-coding-taste`, scope `<start>...HEAD`. Pass the ticket and/or spec references (file path, GitHub issue #, URL), if any.
3. Call the Skill tool with `code-review`, fixed point `<start>`, passing the same references.
4. Fix all issues it raises, and commit.
5. If step 4 made commits, call the Skill tool with `apply-coding-taste` again, scope `<last commit before the fixes>...HEAD`. Pass the same references.
6. Run the full test suite one more time. If a test fails, fix the cause and commit. If a part of the suite can't run, say so in your report.

If a pass of `apply-coding-taste` ends with an outcome other than `done`, such as `format failed`, stop too. Don't fix what it reports, and don't run it again. The user decides.
