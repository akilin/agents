---
name: apply-coding-taste
description: "Apply my coding preferences (approach rules, then style rules) to a git range or files, and commit. Only run it when implement or implement-spec calls it, or when the user asks for it by name."
---

Apply the built-in preferences to code that already works, in the two **deferred passes**:

1. **Approach pass**: is this the right approach? Following an approach rule can change behaviour, so this pass needs judgement and passing tests.
2. **Style pass**: is this written our way? It makes only mechanical fixes, which never change what the app does. It also applies the deferred rules of the repo, which `CODING_STANDARDS.md` points to. In repos with a root `format.sh`, it also fixes what that script reports.

The approach pass runs first, because the style rules also apply to the code it changes. Each pass runs in its own fresh sub-agent and makes its own commits, so either one can be reverted alone.

Don't read these files yourself: `approach-pass.md`, `style-pass.md`, `approach/`, `style/` and the files that `CODING_STANDARDS.md` points to. The sub-agents own them. This keeps the preferences out of the agent that writes the code.

## Process

### 1. Pin the scope

The scope is one of:

- **A git range**, e.g. `main...HEAD`: the passes apply the preferences only to the lines the range adds or changes.
- **Paths or globs**: the passes apply them to those files in full.

If the user or calling skill gave no scope, ask for it. Confirm the scope resolves and isn't empty. Stop here on a bad scope.

The working tree must be clean. If it isn't, stop and tell the user.

### 2. Choose the passes

List the files in the scope. For a git range, use `git diff --name-only <range>`. Skip a pass only in the cases below.

**Approach pass**: skip it only if every file in the scope is Markdown. Any other file type starts the pass. The pass selects its own rules, and reports `done` with no commits if none match.

**Style pass**: skip it only if every file in the scope is Markdown that `format.sh` does not format. Read `format.sh` to find out. Without a `format.sh`, no Markdown is formatted. Any other file type starts the pass, also one that you don't know.

### 3. Run the passes

Run each pass that you did not skip in its own fresh general-purpose sub-agent, in the foreground, one after the other:

1. **Approach pass**, on the default model, with this prompt: "Read `<absolute path to this skill>/approach-pass.md` and follow it. Scope: `<scope>`." If the user or calling skill gave a spec or ticket, add: "Spec or ticket: `<path or reference>`."
2. **Style pass**, with `model: sonnet` and this prompt: "Read `<absolute path to this skill>/style-pass.md` and follow it. Scope: `<scope>`." Don't give it the spec or ticket.

If the outcome of a pass is anything but `done`, don't start the next pass. Report as in step 4, then wait for the user. Don't fix what the pass reports, and don't run it again unasked.

### 4. Report

Relay the report of each pass that ran, shortened. Keep:

- the outcome of each pass
- the commits made and the files touched
- each skipped pass, with the reason
- every edit that was skipped or reverted, with its reason
- every conflict between an approach rule and the spec or ticket
- the applied approach rules, and the line for each rule that the style pass fixed by hand
- every finding that is left after `format failed`, with its file, line, rule and message
