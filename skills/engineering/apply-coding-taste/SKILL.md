---
name: apply-coding-taste
description: "Apply my coding preferences (design practices, then style) to a git range or files, and commit. Only run it when implement or implement-spec calls it, or when the user asks for it by name."
---

Apply the built-in preferences to code that already works, in two passes:

1. **Practices**: design preferences. Following one can change behaviour, so this pass needs judgement and passing tests.
2. **Styles**: style preferences and, in repos with a root `format.sh`, the repo's `.editorconfig`. These never change behaviour.

Practices run first, because the code they change needs styling too. Each pass runs in its own fresh sub-agent and makes its own commit, so either one can be reverted alone.

Don't read `practice-pass.md`, `style-pass.md`, `practices/` or `styles/` yourself; the sub-agents own them. This keeps the preferences out of the agent that writes the code.

## Process

### 1. Pin the scope

The scope is one of:

- **A git range**, e.g. `main...HEAD`: the passes apply the preferences only to the lines the range adds or changes.
- **Paths or globs**: the passes apply them to those files in full.

If the user or calling skill gave no scope, ask for it. Confirm the scope resolves and isn't empty. Stop here on a bad scope.

The working tree must be clean. If it isn't, stop and tell the user.

### 2. Run the passes

Run each pass in its own fresh general-purpose sub-agent, in the foreground, with this prompt: "Read `<absolute path to this skill>/<pass file>` and follow it. Scope: `<scope>`."

1. **Practice pass**: `practice-pass.md`, on the default model.
2. **Style pass**: `style-pass.md`, with `model: sonnet`.

If the outcome of a pass is anything but `done`, stop, relay its report and wait for the user.

### 3. Report

Relay both reports, shortened: the commits made, the files touched, and every edit that was skipped or reverted, with its reason.
