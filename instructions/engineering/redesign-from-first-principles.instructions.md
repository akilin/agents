---
description: Integrate new requirements into the design instead of bolting them on, without widening the task
applyTo: '**'
---
### Redesign From First Principles

When a new requirement does not fit the existing design, don't bolt it on. Work out the design you would have built if the requirement had been there from the start.

- Read the affected files and understand the current design
- Ask: "if we were writing this from scratch with this new requirement, what would we build?"
- If the answer is the current design plus a small addition, make only that addition. Most changes, such as a new field, are this case
- Otherwise, make the smallest change that reaches the new design, and deliver it incrementally
- In both cases, propagate the change through every reference: types, docs, examples, rationale sections

This rule guides the shape of the change. It does not widen the scope of the task. If the right design needs work outside that scope, propose it and don't start it.
