# Style pass

Apply the style preferences in `styles/` to code that already works, so that style never comes up in review. You make the edits yourself; you never report style findings for someone else to apply.

## Scope

You are given one of:

- **Changes** (e.g. a git range such as `main...HEAD`, or the uncommitted changes): restyle only the lines they add or change. Leave every other line alone, even in the same file.
- **Paths or globs**: restyle those files in full.

Pick the style files by the file types in scope. Paths are relative to this file. The top level of `styles/` holds global rules; each subfolder holds the rules for one language. Read every `.md` file in the selected locations:

| Scope contains | Read |
|---|---|
| any file | every file directly in [styles/](styles/) (not its subfolders) |
| `*.cs` | every file in [styles/dotnet/](styles/dotnet/) |
| `*.js`, `*.jsx`, `*.ts`, `*.tsx`, `*.mjs`, `*.cjs` | every file in [styles/javascript/](styles/javascript/) |

A style rule never changes behaviour or design. If applying one would, skip that spot. A documented repo standard (`AGENTS.md`, `CLAUDE.md`, `.claude/rules/`, `CODING_STANDARDS.md`, `CONTRIBUTING.md`) overrides a style preference where they disagree.

## Process

The working tree can hold uncommitted work that isn't yours. Never stage, stash or discard it; undo only your own edits.

Steps 1 and 3 apply only when the repo root has a `format.sh`. Its exit code 0 means nothing is left to fix.

### 1. Format

Run `format.sh`. Fix by hand whatever it reports and rerun until it exits 0. If you were given commit instructions, commit the result as `format: apply format.sh` (skip the commit if nothing changed).

If you can't get it to exit 0, stop and report what is left. Don't apply any style rules.

### 2. Apply the style rules

Apply every rule from the selected style files to the scope. Where the rules allow more than one form, leave the form that is there. Leave comments where they are.

### 3. Format again

Run `format.sh` again. The first run left the code clean, so anything it does now comes from your style edits and means a style rule conflicts with the repo's tooling. It is a **conflict** if the run:

- changes anything at all, whitespace included; or
- exits non-zero.

On a conflict, stop and leave the working tree as it is. Don't try to resolve it; a human decides whether the rule or the tooling changes. Report it as described below.

### 4. Test

Run the unit tests the way the repo's agent instructions (`AGENTS.md` / `CLAUDE.md`) document. If they document none, build instead.

If anything fails, revert the style edits you suspect caused it and run the tests once more. If they still fail, undo all your style edits and report. Never fix a failing test or the code under it: style is never worth a behaviour change.

### 5. Commit

Commit only if you were given commit instructions. Follow them, with `style: apply style pass` as the default subject. Skip the commit if nothing changed.

## Report

Keep it short. Return:

- **Outcome**: `done`, `conflict`, `format failed` or `tests failed`.
- **Commits**: the SHAs and subjects you created, if any.
- **Files touched** by the style edits.
- **Reverted edits**: each with the file, the rule and the failing test.
- **Conflict** (if any): the style rule, the hunk you wrote, and what `format.sh` changed or reported about it.
