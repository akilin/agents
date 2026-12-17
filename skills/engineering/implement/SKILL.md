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
2. Call the Skill tool with `apply-coding-taste`, scope `<start>...HEAD`, commit instructions "commit each pass on its own".
3. Call the Skill tool with `code-review`, fixed point `<start>`, passing the ticket or spec you implemented, if any.
4. Fix all issues it raises, and commit.
5. Call the Skill tool with `apply-coding-taste` again, scope `<last commit before the fixes>...HEAD`, commit instructions "commit each pass on its own".
