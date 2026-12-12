---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

If the user passes a ticket reference, fetch it (and its spec, if any) from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

Call the Skill tool with "tdd" where possible, at pre-agreed seams.

When the work is done (`<start>` is the last commit before your work):

1. Run the full test suite. Once it passes, commit.
2. Call the Skill tool with `apply-coding-taste`, scope `<start>...HEAD`, commit instructions "commit each pass on its own".
3. Call the Skill tool with `code-review`, fixed point `<start>`.
4. Fix all issues it raises, and commit.
5. Call the Skill tool with `apply-coding-taste` again, scope `<last commit before the fixes>...HEAD`, commit instructions "commit each pass on its own".
