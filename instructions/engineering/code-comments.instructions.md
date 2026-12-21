---
description: When and how to write code comments
applyTo: '**'
---
### Comments
Default to no comments. Don't comment anything that a competent reader could work out from the code, the names and the rest of the repo. If something needs explaining, first try a more descriptive name or an extracted, well-named method.

Write a comment only when a reader would ask "why is it done this way?" and the code cannot answer. Such code looks wrong, unnecessary or improvable, and someone might "fix" it and break something. Give that reason, not a description of the code. It is one of:
- an alternative or obvious approach that we chose not to take. Name it and say why: "no cancellation token. The payment is already captured, so this write must finish even during shutdown"
- a workaround for a dependency bug or limitation. Link the issue and say when to remove it: "workaround for <issue link>, remove once fixed"
- external behavior that contradicts the types or docs: "the SDK declares this non-nullable, but the API returns null when <condition>"
- an accepted limitation or shortcut: "loads every row, which is ok for now. Add paging if the table grows"
- a suppressed compiler or analyzer check, such as `#pragma warning disable`, `eslint-disable` or `@ts-expect-error`. Say why the check does not apply here: "the container owns this instance and disposes it". Skip the comment when the reason is obvious from the surrounding code
- a link to the source of copied code or a non-obvious constant

Don't write doc comments such as XML docs, JSDoc or docstrings. Names and signatures are the documentation. The exception is the public API of a package that other repos consume. Document that API, and say what the signature does not.
