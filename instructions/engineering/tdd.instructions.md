---
description: Default to test-driven development for features and bug fixes
applyTo: '**'
---
### Test-driven development (TDD)
Default to TDD for features and bug fixes. Load the `tdd` skill before you write the code, and also before you add a test for code that already exists. In short, write a failing test first, see it fail for the expected reason, then write the minimal code that makes it pass. For a bug fix, the test reproduces the bug.

Exceptions:
- throwaway code: prototypes, spikes, one-off scripts
- no behavior change: refactors, renames, moves, formatting
- no logic to test: docs, configuration, dependency bumps, generated code
- results judged by eye: layout, styling, copy
