---
description: Make the smallest change that solves the problem
applyTo: '**'
---
### Minimize the Diff

Make the smallest change that solves the problem. Fewer lines beat "elegant" boilerplate.

- Prefer deleting code to adding it
- Don't add abstractions, layers or options for needs that don't yet exist
- Leave unrelated code as it is

Small means less to review, not a shortcut. Don't shrink the diff by skipping tests, patching a symptom or making the code harder to read.
