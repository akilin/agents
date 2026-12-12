---
name: apply-coding-taste
description: "Apply my coding preferences (design practices, then style) to any code: a git range, uncommitted changes or files. Commits only when told to. Only run it when implement or implement-spec calls it, or when the user asks for it by name."
---

Apply the built-in preferences to code that already works, in two passes:

1. **Practices**: design preferences. Following one can change behaviour, so this pass needs judgement and passing tests.
2. **Styles**: style preferences and, in repos with a root `format.sh`, the repo's `.editorconfig`. These never change behaviour.

Practices run first, because the code they change needs styling too. Each pass runs in its own fresh sub-agent. Nothing gets committed unless the user or calling skill gives commit instructions.

Don't read `practice-pass.md`, `style-pass.md`, `practices/` or `styles/` yourself; the sub-agents own them. This keeps the preferences out of the agent that writes the code.

## Process

### 1. Pin the scope

The scope is whatever the user or calling skill points at:

- **Changes**, e.g. a git range (`main...HEAD`) or the uncommitted changes: the passes change only the added or changed lines.
- **Paths or globs**: the passes change those files in full.

If the user or calling skill gave no scope, ask for it. Confirm the scope resolves and isn't empty. Stop here on a bad scope.

### 2. Run the practice pass

Spawn a fresh general-purpose sub-agent in the foreground, on the default model, with this prompt: "Read `<absolute path to this skill>/practice-pass.md` and follow it. Scope: `<scope>`. Commit instructions: `<commit instructions, or "none">`."

If its outcome is anything but `done`, stop, relay its report and wait for the user.

### 3. Run the style pass

Spawn a fresh general-purpose sub-agent in the foreground with `model: sonnet` and this prompt: "Read `<absolute path to this skill>/style-pass.md` and follow it. Scope: `<scope>`. Commit instructions: `<commit instructions, or "none">`." If the practice pass left its edits uncommitted, add them to the scope.

If its outcome is anything but `done`, stop, relay its report and wait for the user.

### 4. Report

Relay both reports, shortened: the commits made (if any), the files touched, and every edit that was skipped or reverted, with its reason.
