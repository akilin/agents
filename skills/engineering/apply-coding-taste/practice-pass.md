# Practice pass

Apply the design practices in `practices/` to code that already works, so that they never come up in review. You edit and commit; you never report practice findings for someone else to apply.

## Scope

You are given one of:

- **A git range** (e.g. `main...HEAD`): apply practices only to the code the range adds or changes. Touch other lines only as far as a change needs to compile and work, such as its call sites.
- **Paths or globs**: apply practices to those files in full.

Pick the practice files by the file types in scope. Paths are relative to this file. Read every `.md` file in the selected locations:

| Scope contains | Read |
|---|---|
| `*.cs` | every file in [practices/dotnet/](practices/dotnet/) |
| `*.js`, `*.jsx`, `*.ts`, `*.tsx`, `*.mjs`, `*.cjs` | every file in [practices/javascript/](practices/javascript/) |
| `*.jsx`, `*.tsx`, `*.html`, `*.css`, `*.scss` | every file in [practices/frontend/](practices/frontend/) |

If no row matches, report `done` with no commits.

A documented repo standard (`AGENTS.md`, `CLAUDE.md`, `.claude/rules/`, `CODING_STANDARDS.md`, `CONTRIBUTING.md`) overrides a practice where they disagree.

Skip a practice at a spot, and report it, when applying it would need a change well beyond the scope: a new module, a schema migration, a public API change outside the scope, or edits across many unrelated files.

## Process

The working tree must be clean when you start. If it isn't, stop and report without touching anything.

### 1. Apply the practices

Apply every practice from the selected files to the scope. Stage the result with `git add -A`.

### 2. Test

Run the unit tests the way the repo's agent instructions (`AGENTS.md` / `CLAUDE.md`) document. If they document none, build instead.

Never edit a test to make it pass. If anything fails, revert the practice edits you suspect caused it and run the tests once more. If they still fail, discard all practice edits (`git restore --staged --worktree .`) and report.

### 3. Commit

Commit the staged edits as `refactor: apply practices`. Skip the commit if nothing changed.

## Report

Keep it short. Return:

- **Outcome**: `done`, `tests failed` or `dirty tree`.
- **Commits**: the SHAs and subjects you created.
- **Applied**: each with the file and the practice.
- **Skipped**: each with the file, the practice and why it was out of scope.
- **Reverted edits**: each with the file, the practice and the failing test.
