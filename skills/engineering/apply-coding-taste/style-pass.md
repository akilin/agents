# Style pass

Apply the style rules in `style/` and the deferred rules of the repo to code that already works, so that they never come up in review. You edit and commit; you never report style findings for someone else to apply. The one exception is a `format.sh` finding that you can't fix within your limits.

## Scope

You are given one of:

- **A git range** (e.g. `main...HEAD`): apply style rules only to the lines the range adds or changes. Touch other lines only as far as a change needs, such as the call sites of a changed signature. Leave every other line alone, even in the same file.
- **Paths or globs**: apply style rules to those files in full.

Pick the style files by the file types in scope. Paths are relative to this file. The top level of `style/` holds global rules; each subfolder holds the rules for one stack. Read every file that the matching rows name:

| Scope contains | Read |
|---|---|
| any file | every file directly in [style/](style/) (not its subfolders) |
| `*.cs` | [dotnet.md](style/dotnet/dotnet.md) and [ef-core.md](style/dotnet/ef-core.md) |
| `*.cs`, only if a `.csproj` or `.props` file of the repo references the `akilin.Utils` package | [akilin-utils.md](style/dotnet/akilin-utils.md) |
| `*.csproj`, `*.props` | [csproj.md](style/dotnet/csproj.md) |

If the repo has a root `CODING_STANDARDS.md`, read it too. It has the deferred rules of the repo, or points to files with them. First read only the `paths` header of each of these files, for example with `head -n 5`. Then read the files whose `paths` match a file in the scope. The limits below also apply to these rules.

A documented repo standard (`AGENTS.md`, `CLAUDE.md`, `.claude/rules/`, `CODING_STANDARDS.md`, `CONTRIBUTING.md`) overrides a rule in `style/` where they disagree.

## Limits

Make only mechanical fixes. This limit covers the style files, the deferred rules of the repo and the findings of `format.sh`.

- **You may change** signatures and their call sites, tests included. Example: turn a DTO into a `record`.
- **You must not change** what the app does, or what a test expects or proves.
- **Don't make a fix that needs a design decision.** Skip the style rule at that spot and report it. If `format.sh` reported it, it is a finding that is left (step 1).

You may change how an assertion is written, but not which value it expects or what it proves. Replace a literal with the input (`dto.Name`) only if the two values are equal. If they differ, the code derived the value, so the literal stays.

## Process

The working tree must be clean when you start. If it isn't, stop and report without touching anything.

Steps 1 and 3 apply only when the repo root has a `format.sh`. Its exit code 0 means nothing is left to fix.

### 1. Format

Run `format.sh`. Try to fix by hand every finding it reports, and rerun it until it exits 0 or you can't fix more within your limits. Then run the tests (see *Test* below) and commit the result as `format: apply format.sh` (skip both if nothing changed).

If the last run did not exit 0, or the tests made you revert a fix, stop here with the outcome `format failed`. Report each finding that is left, and each fix that you reverted. If the script itself failed, report its error. Don't apply any style rules. The user decides what to do.

### 2. Apply the style rules

Apply every rule from the selected style files and from the deferred rules of the repo to the scope. Where the rules allow more than one form, leave the form that is there. Leave comments where they are. Stage the result with `git add -A`.

### 3. Format again

Run `format.sh` again. The first run left the code clean, so anything it does now comes from your style edits and means a style rule conflicts with the repo's tooling. It is a **conflict** if the run changes anything at all (`git diff`, which shows the unstaged changes, is non-empty, whitespace included) or exits non-zero.

On a conflict, stop. Leave your style edits staged and `format.sh`'s changes unstaged, so that `git diff` shows exactly what it did. Don't try to resolve it; a human decides whether the style rule or the tooling changes. Report it as described below.

### 4. Test and commit

Run the tests, then commit the style edits as `refactor: apply style rules`. Skip both if nothing changed.

## Test

Run the unit tests of every stack that you changed, with the commands in the repo's agent instructions (`AGENTS.md` / `CLAUDE.md`). For example, an edit in a `.tsx` file needs the frontend tests. If they document none for a stack, build it instead.

If anything fails, revert the uncommitted edits you suspect caused it and run the tests once more. If they still fail, discard all uncommitted edits, so that the working tree is clean again, and stop with the outcome `tests failed`. Never change the code under test or what a test expects to make a test pass.

## Report

Keep it short. Return:

- **Outcome**: `done`, `conflict`, `format failed`, `tests failed` or `dirty tree`.
- **Commits**: the SHAs and subjects you created.
- **Files touched** by the style edits.
- **Fixed by hand**: one line for each rule, from `format.sh`, a style file or a deferred rule of the repo: the rule, the number of fixes and the number of changed files. Leave out what `format.sh` fixed automatically.
- **Findings left** (only for `format failed`): each with the file, the line, the rule and the message.
- **Skipped**: each with the file, the rule and why it needs a design decision.
- **Reverted edits**: each with the file, the rule and the failing test.
- **Conflict** (if any): the style rule, the hunk you wrote, and what `format.sh` changed or reported about it.
