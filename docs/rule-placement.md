# Where a rule goes

A rule is **upfront** or **deferred**. [GLOSSARY.md](../GLOSSARY.md) defines both.

Models do their best work with few tokens in context, so the implementer's context is expensive. It pays for an upfront rule in every session, even when the rule is not relevant. A deferred rule costs it nothing: a fresh agent applies it later on the same branch, before the code reaches other developers or users.

So a rule is **deferred** by default. To decide, ask: "If the implementer gets this wrong and the deferred pass fixes it, what do we waste?" Count the later tickets of the same spec too: `implement-spec` runs the deferred passes one time, after all tickets.

- **Only a small edit: deferred**, even if the mistake is common. Examples: `sealed` classes, a nested ternary, a DTO that should be a `record`.
- **Work already built on top of it: upfront.** Examples: a column type that needs a new migration, an entity design that other tickets use.
- **Knowledge that only the implementer has: upfront.** An agent in a deferred pass sees the code, but not the reasons behind it. Example: a comment that explains why the code looks wrong but is correct.
- **A failed check that must stay in the implementer's loop: upfront, if** the mistake is common and the rule fits in one or two lines. First ask if the check itself can be deferred. Most can, but a compiler error can't. Example: the empty EF constructor of an entity fails with CS8618, so say which pragma to use.

These are examples, not a full list. If you are not sure, choose deferred. Move the rule when you see it cost real work.

## Which checks stop the implementer

A failed check costs the implementer an error output and a retry. So a check is upfront only if:

- **the fix spreads** into signatures, callers or many tests. Example: blocking on async.
- **the code is a bug**, so the fix changes what the app does or what a test proves. Example: an `expect` inside an `if`, which may never run.

Every other check is deferred, even if the mistake is common. Example: `Console.WriteLine`.

## Prose, a tool, or both

- An upfront rule can have both. Its prose is one or two lines.
- A deferred rule has one source. If a tool covers it fully, it has no prose. If a tool covers part of it, the prose states only the gap.
