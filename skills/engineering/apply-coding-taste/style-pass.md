# Style pass

Apply the style preferences in `styles/` to code that already works, so that style never comes up in review. You edit and commit; you never report style findings for someone else to apply.

## Scope

You are given one of:

- **A git range** (e.g. `main...HEAD`): restyle only the lines the range adds or changes. Leave every other line alone, even in the same file.
- **Paths or globs**: restyle those files in full.

Pick the style files by the file types in scope. Paths are relative to this file. The top level of `styles/` holds global rules; each subfolder holds the rules for one language. Read every `.md` file in the selected locations:

| Scope contains | Read |
|---|---|
| any file | every file directly in [styles/](styles/) (not its subfolders) |
| `*.cs` | every file in [styles/dotnet/](styles/dotnet/) |
| `*.js`, `*.jsx`, `*.ts`, `*.tsx`, `*.mjs`, `*.cjs` | every file in [styles/javascript/](styles/javascript/) |

A style rule never changes behaviour or design. If applying one would, skip that spot. A documented repo standard (`AGENTS.md`, `CLAUDE.md`, `.claude/rules/`, `CODING_STANDARDS.md`, `CONTRIBUTING.md`) overrides a style preference where they disagree.

## Process

The working tree must be clean when you start. If it isn't, stop and report without touching anything.

Steps 1 and 3 apply only when the repo root has a `format.sh`. Its exit code 0 means nothing is left to fix.

### 1. Format

Run `format.sh`. Fix by hand whatever it reports and rerun until it exits 0. Commit the result as `format: apply format.sh` (skip the commit if nothing changed).

If you can't get it to exit 0, stop and report what is left. Don't apply any style rules.

### 2. Apply the style rules

Apply every rule from the selected style files to the scope. Where the rules allow more than one form, leave the form that is there. Leave comments where they are. Stage the result with `git add -A`.

### 3. Format again

Run `format.sh` again. The first run left the code clean, so anything it does now comes from your style edits and means a style rule conflicts with the repo's tooling. It is a **conflict** if the run changes anything at all (`git diff`, which shows the unstaged changes, is non-empty, whitespace included) or exits non-zero.

On a conflict, stop. Leave your style edits staged and `format.sh`'s changes unstaged, so that `git diff` shows exactly what it did. Don't try to resolve it; a human decides whether the rule or the tooling changes. Report it as described below.

### 4. Test

Run the unit tests the way the repo's agent instructions (`AGENTS.md` / `CLAUDE.md`) document. If they document none, build instead.

If anything fails, revert the style edits you suspect caused it and run the tests once more. If they still fail, discard all style edits, so that the working tree is clean again, and report. Never fix a failing test or the code under it: style is never worth a behaviour change.

### 5. Commit

Commit the style edits as `style: apply style pass`. Skip the commit if nothing changed.

## Report

Keep it short. Return:

- **Outcome**: `done`, `conflict`, `format failed`, `tests failed` or `dirty tree`.
- **Commits**: the SHAs and subjects you created.
- **Files touched** by the style edits.
- **Reverted edits**: each with the file, the rule and the failing test.
- **Conflict** (if any): the style rule, the hunk you wrote, and what `format.sh` changed or reported about it.
