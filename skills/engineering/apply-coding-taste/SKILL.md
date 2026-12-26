---
name: apply-coding-taste
description: "Apply my coding preferences (design practices, then conventions) to a git range or files, and commit. Only run it when implement or implement-spec calls it, or when the user asks for it by name."
---

Apply the built-in preferences to code that already works, in the two **deferred passes**:

1. **Practice pass**: is this the right design? Following a practice can change behaviour, so this pass needs judgement and passing tests.
2. **Conventions pass**: is this written our way? It makes only mechanical fixes, which never change what the app does. In repos with a root `format.sh`, it also fixes what that script reports.

The practice pass runs first, because the conventions also apply to the code it changes. Each pass runs in its own fresh sub-agent and makes its own commits, so either one can be reverted alone.

Don't read `practice-pass.md`, `conventions-pass.md`, `practices/` or `conventions/` yourself; the sub-agents own them. This keeps the preferences out of the agent that writes the code.

## Process

### 1. Pin the scope

The scope is one of:

- **A git range**, e.g. `main...HEAD`: the passes apply the preferences only to the lines the range adds or changes.
- **Paths or globs**: the passes apply them to those files in full.

If the user or calling skill gave no scope, ask for it. Confirm the scope resolves and isn't empty. Stop here on a bad scope.

The working tree must be clean. If it isn't, stop and tell the user.

### 2. Choose the passes

List the files in the scope. For a git range, use `git diff --name-only <range>`. Don't start a pass that has nothing to check.

**Practice pass**: skip it if no row matches a file in the scope. Paths are relative to this file.

| Scope contains | Practices |
|---|---|
| `*.cs` | `practices/dotnet/` |
| `*.js`, `*.jsx`, `*.ts`, `*.tsx`, `*.mjs`, `*.cjs` | `practices/javascript/` |
| `*.jsx`, `*.tsx`, `*.html`, `*.css`, `*.scss` | `practices/frontend/` |

**Conventions pass**: skip it only if every file in the scope is Markdown that `format.sh` does not format. Read `format.sh` to find out. Without a `format.sh`, no Markdown is formatted. Any other file type starts the pass, also one that you don't know.

### 3. Run the passes

Run each pass that you did not skip in its own fresh general-purpose sub-agent, in the foreground, one after the other:

1. **Practice pass**, on the default model, with this prompt: "Read `<absolute path to this skill>/practice-pass.md` and follow it. Scope: `<scope>`. Practices: `<absolute path of each matching folder>`." If the user or calling skill gave a spec or ticket, add: "Spec or ticket: `<path or reference>`."
2. **Conventions pass**, with `model: sonnet` and this prompt: "Read `<absolute path to this skill>/conventions-pass.md` and follow it. Scope: `<scope>`." Don't give it the spec or ticket.

If the outcome of a pass is anything but `done`, don't start the next pass. Report as in step 4, then wait for the user. Don't fix what the pass reports, and don't run it again unasked.

### 4. Report

Relay the report of each pass that ran, shortened. Keep:

- the outcome of each pass
- the commits made and the files touched
- each skipped pass, with the reason
- every edit that was skipped or reverted, with its reason
- every conflict between a practice and the spec or ticket
- the applied practices, and the line for each rule that the conventions pass fixed by hand
- every finding that is left after `format failed`, with its file, line, rule and message
