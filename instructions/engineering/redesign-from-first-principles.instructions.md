---
description: Redesign to fit a new requirement instead of working around the existing design, without increasing the scope of the task
applyTo: '**'
---
### Redesign from first principles

When a new requirement does not fit the existing design, don't bolt it on. Work out the design you would have built if the requirement had been there from the start.

- Read the affected files and understand the current design
- Ask: "if we were writing this from scratch with this new requirement, what would we build?"
- If the answer is the current design plus a small addition, make only that addition. Most changes, such as a new field, are this case
- Otherwise, make the smallest change that reaches the new design, and deliver it incrementally
- In both cases, apply the change to every reference: types, docs, examples and rationale sections

This rule is about how to design the change. It does not increase the scope of the task. If the right design needs work outside that scope, propose that work and don't start it.
