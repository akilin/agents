---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

If the user passes a ticket reference, fetch it from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

Call the Skill tool with "tdd" where possible, at pre-agreed seams.

Once done, commit your work and finish with these steps. `<base>` is the commit `HEAD` was at before you started.

1. Call the Skill tool with `apply-coding-taste`, scope `<base>...HEAD`.
2. Call the Skill tool with `code-review`, fixed point `<base>`.
3. Note the `HEAD` SHA. Fix all issues raised by the code review, and commit.
4. Call the Skill tool with `apply-coding-taste` again, scope `<noted SHA>...HEAD`, so that it covers only the fixes.
