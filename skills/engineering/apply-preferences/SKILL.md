---
name: apply-preferences
description: "Apply my personal coding preferences to changed code and commit the result: design practices first, then style rules. Use before a code review, so preferences never come up in review, and again over the review fixes. Also use when the user asks to apply practices, styles or preferences to a range or to files."
---

Apply the built-in preferences to code that already works, in two passes:

1. **Practices**: design preferences. Following one can change behaviour, so this pass needs judgement and passing tests.
2. **Styles**: style preferences and, in repos with a root `format.sh`, the repo's `.editorconfig`. These never change behaviour.

Practices run first, because the code they change needs styling too. Each pass runs in its own fresh sub-agent and makes its own commit, so either one can be reverted alone.

Don't read `practice-pass.md`, `style-pass.md`, `practices/` or `styles/` yourself; the sub-agents own them. This keeps the preferences out of the agent that writes the code.

## Process

### 1. Pin the scope

The scope is one of:

- **A git range**, e.g. `main...HEAD`: the passes change only the lines the range adds or changes.
- **Paths or globs**: the passes change those files in full.

If the user or calling skill gave no scope, ask for it. For a range, confirm the ref resolves (`git rev-parse <ref>`) and `git diff <range>` is non-empty. For paths, confirm they exist. Stop here on a bad scope.

The working tree must be clean. If it isn't, stop and tell the user.

### 2. Run the practice pass

Spawn a fresh general-purpose sub-agent in the foreground, on the default model, with this prompt: "Read `<absolute path to this skill>/practice-pass.md` and follow it. Scope: `<scope>`."

If its outcome is anything but `done`, stop, relay its report and wait for the user.

### 3. Run the style pass

Spawn a fresh general-purpose sub-agent in the foreground with `model: sonnet` and this prompt: "Read `<absolute path to this skill>/style-pass.md` and follow it. Scope: `<scope>`."

If its outcome is anything but `done`, stop, relay its report and wait for the user.

### 4. Report

Relay both reports, shortened: the commits made, the files touched, and every edit that was skipped or reverted, with its reason.
