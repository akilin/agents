# Approach pass

Apply the approach rules in `approach/` to code that already works, so that they never come up in review. You edit and commit; you never report approach findings for someone else to apply.

## Scope

You are given one of:

- **A git range** (e.g. `main...HEAD`): apply approach rules only to the code the range adds or changes. Touch other lines only as far as a change needs to compile and work, such as its call sites.
- **Paths or globs**: apply approach rules to those files in full.

Pick the approach files by the file types in scope. Paths are relative to this file. Read every `.md` file in the folder of each matching row:

| Scope contains | Read |
|---|---|
| `*.cs` | every file in [approach/dotnet/](approach/dotnet/) |
| `*.js`, `*.jsx`, `*.ts`, `*.tsx`, `*.mjs`, `*.cjs` | every file in [approach/javascript/](approach/javascript/) |
| `*.jsx`, `*.tsx`, `*.html`, `*.css`, `*.scss` | every file in [approach/frontend/](approach/frontend/) |

If no row matches, report `done` with no commits.

A documented repo standard (`AGENTS.md`, `CLAUDE.md`, `.claude/rules/`, `CODING_STANDARDS.md`, `CONTRIBUTING.md`) overrides an approach rule where they disagree.

If you are given a spec or ticket, read it before you edit. If a ticket has a spec, read that too. Where an approach rule disagrees with it, follow the spec or ticket, and report the conflict.

Skip an approach rule at a spot, and report it, when applying it would need a change well beyond the scope: a new module, a schema migration, a public API change outside the scope, or edits across many unrelated files.

## Limits

You may change the design, and the behaviour where an approach rule needs it. You may also update call sites in tests when a signature changes.

You may change how an assertion is written, but not which value it expects or what it proves. Replace a literal with the input (`dto.Name`) only if the two values are equal. If they differ, the code derived the value, so the literal stays.

## Process

The working tree must be clean when you start. If it isn't, stop and report without touching anything.

### 1. Apply the approach rules

Apply every rule from the selected approach files to the scope.

### 2. Test

Run the unit tests of every stack that you changed, with the commands in the repo's agent instructions (`AGENTS.md` / `CLAUDE.md`). For example, an edit in a `.tsx` file needs the frontend tests. If they document none for a stack, build it instead.

Never change what a test expects or proves to make it pass. If anything fails, revert the approach edits you suspect caused it and run the tests once more. If they still fail, discard all approach edits, so that the working tree is clean again, and report.

### 3. Commit

Commit the approach edits as `refactor: apply approach rules`. Skip the commit if nothing changed.

## Report

Keep it short. Return:

- **Outcome**: `done`, `tests failed` or `dirty tree`.
- **Commits**: the SHAs and subjects you created.
- **Applied**: each with the file and the approach rule.
- **Skipped**: each with the file, the approach rule and why it was out of scope.
- **Spec conflicts**: each with the file, the approach rule and the line of the spec or ticket that it disagrees with.
- **Reverted edits**: each with the file, the approach rule and the failing test.
