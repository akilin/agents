---
description: Make the smallest change that solves the problem
applyTo: '**'
---
### Minimize the diff

Make the smallest change that solves the problem. Prefer fewer lines to "elegant" boilerplate.

- Prefer deleting code to adding it
- Don't add abstractions, layers or options for needs that don't yet exist
- Leave unrelated code as it is

The purpose of a small diff is to give the reviewer less to read. Don't shrink the diff by skipping tests, fixing only a symptom or making the code harder to read.
