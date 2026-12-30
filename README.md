# agents

My personal skills and instructions for coding agents (Claude Code and GitHub Copilot), packaged with [APM](https://github.com/microsoft/apm) (Agent Package Manager).

Most of these are tailored to my preferred project layout and conventions, especially the .NET ones. They are not simple drop-in rules for any codebase.

## Quick start

Add an `apm.yml` to your project (or add these lines to an existing one):

```yaml
name: my-project
version: 0.0.0
targets: [claude, copilot]   # agents to deploy to; drop the one you don't use
dependencies:
  apm:
    # General skills: /grilling, /handoff, /ask-questions, plus a communication style rule
    - akilin/agents/packs/general
    # Engineering workflow skills: specs, tickets, TDD, review and more, plus code comment, TDD, redesign and diff size rules. Includes the general pack
    - akilin/agents/packs/engineering
    # .NET conventions: 4 .NET instructions and a testing skill. Includes the engineering pack
    - akilin/agents/packs/dotnet
    # Frontend conventions: a testing skill for React web apps and a rule to load it. Includes the engineering pack
    - akilin/agents/packs/frontend
```

A pack installs the packs it builds on: `dotnet` and `frontend` install `engineering`, and `engineering` installs `general`. List only the packs you want, and drop a line that another listed pack already covers.

Then run `apm install`. Anything in the [catalog](#catalog) can also be installed on its own by its path.

## Usage

Install APM:

```sh
curl -sSL https://aka.ms/apm-unix | sh      # macOS / Linux
brew install apm                            # macOS with Homebrew
irm https://aka.ms/apm-windows | iex        # Windows (PowerShell)
```

Common commands:

```sh
apm install akilin/agents/packs/dotnet   # add one dependency and record it in apm.yml
apm install                              # install everything listed in apm.yml
apm outdated                             # check for newer versions
apm update                               # update to them
apm prune                                # remove packages no longer listed in apm.yml
```

Dependencies follow `main`. The exact commit is recorded in `apm.lock.yaml`, but `apm update` pulls whatever is on `main` at the time. To stay on a known version, pin a commit: `akilin/agents/packs/dotnet#<sha>`.

See the [APM docs](https://microsoft.github.io/apm/) for everything else.

## Catalog

**Skills** are procedures the agent follows when a task calls for them, or when you invoke them as `/name`. **Instructions** are rules that apply automatically to files matching their glob.

### general pack

`akilin/agents/packs/general` installs all of the items below. Most if not all of the skills are adapted from [Matt Pocock's skills](#credits).

| Name | Type | What it does | Install path |
|---|---|---|---|
| `grilling` | skill | Run `/grilling <plan>` to be interviewed in rounds of questions, each with a recommended answer, until the plan or design holds up. The agent also reaches for it when you ask to be grilled. | `akilin/agents/skills/general/grilling` |
| `handoff` | skill | Run `/handoff` to compact the current conversation into a handoff document for another agent to pick up. | `akilin/agents/skills/general/handoff` |
| `ask-questions` | skill | Run `/ask-questions` when you come back to a session, to catch decisions, questions and approvals you missed. Asks in rounds, each question with its context and a recommended answer, until each has an answer. | `akilin/agents/skills/general/ask-questions` |
| `communication-style` | instruction | Applies to `**` (every file). Responses in Simplified Technical English (ASD-STE100): active voice, one idea per sentence, common words. "-ing" verbs only for progress notes such as "Checking that it compiles", not to join clauses. Still says what is uncertain or not verified. Also cuts AI writing patterns from replies and other prose, such as docs, skills, commit messages and PR descriptions: no praise openers, no "not just X, but Y", no dashes as punctuation, no AI vocabulary. That part is adapted from [pstack](#credits)'s `unslop` skill. | `akilin/agents/instructions/general/communication-style.instructions.md` |

### engineering pack

`akilin/agents/packs/engineering` installs all of the items below, plus the [general pack](#general-pack). Most if not all are adapted from [Matt Pocock's skills](#credits).

> [!NOTE]
> Run `/setup-akilin-skills` once per repo before using the other skills in this pack. It configures the issue tracker (GitHub or local files) and the domain doc layout they rely on.
>
> In repos with .NET, Vitest or Playwright tests, it also writes a `test.sh` at the repo root and tells agents to run every test through it: a short command, no output on success and only the failures on failure. .NET tests need the Microsoft.Testing.Platform runner, and frontend tests need pnpm. If a full run of the Vitest tests passes, the script also runs `oxlint` and `tsc -b`, so it needs both packages in the frontend. `test.sh` holds the targets and paths of the repo, and calls the scripts in `scripts/`, which come from `sync-configs`.
>
> Re-run the skill to add a target. Run `/sync-configs` after `apm update` to update the scripts.
>
> In repos with .NET or a frontend, also run `/sync-configs format.sh`. The `apply-coding-taste` style pass runs this script before and after it applies the style rules. The script applies the `.editorconfig` of the repo to .NET code. On the frontend, it runs `oxlint` with fixes and `oxfmt`. It reports what is left to fix by hand, so the deferred rules stay out of the implementer's context.

**Skills** (install path: `akilin/agents/skills/engineering/<name>`)

| Name | What it does |
|---|---|
| `setup-akilin-skills` | Run `/setup-akilin-skills` to configure the repo's issue tracker and domain doc layout for this pack, and to add `test.sh`, one command for .NET, Vitest and Playwright tests that prints only the failures. |
| `sync-configs` | Run `/sync-configs` to bring the shared configs into a repo, or to update them after `apm update`. The configs are `.editorconfig`, `Linting.props`, the ban files `BannedSymbols.txt` and `BannedSymbols.Deferred.txt`, the frontend configs `oxlint.config.ts` and `oxfmt.config.ts`, the formatter `format.sh`, and the test scripts that `test.sh` calls: `scripts/dotnet-test.sh`, `scripts/spa-test.sh` and `scripts/playwright-test.sh`. A script merges each update into the file of the repo, so rules that the repo added or removed stay that way. A repo gets only the configs that you name. `oxlint.config.ts` imports the lint rules of `@akilin/api-kit`, and the skill says which lines to delete in a repo without that package. |
| `grill-with-docs` | Run `/grill-with-docs` to be interviewed about a plan or design, writing ADRs and glossary entries as you go. Runs `grilling` and `domain-modeling` together. `grilling` comes from the general pack, which this pack installs. |
| `wayfinder` | Run `/wayfinder <idea>` to plan work too big for one session as a map of decision tickets on the issue tracker, then `/wayfinder <map>` to resolve them, usually one per session, until the way is clear. It plans and does not build. Uses `grilling` from the general pack, which this pack installs. |
| `domain-modeling` | Builds and sharpens the domain model: codebase terminology, `GLOSSARY.md` and ADRs. |
| `codebase-design` | Shared vocabulary for designing deep modules: interfaces, seams, testability. |
| `create-design-system` | Run `/create-design-system <screenshots>` to derive design tokens and component primitives from screenshots, shown as a style guide page. |
| `prototype` | Builds a throwaway prototype to answer a design question about logic or UI. |
| `research` | Investigates a question against primary sources and saves the findings as Markdown in the repo. |
| `to-spec` | Run `/to-spec` to turn the current conversation into a spec on the issue tracker. |
| `to-tickets` | Run `/to-tickets` to break a plan or spec into tracer-bullet tickets with blocking edges. |
| `implement` | Run `/implement` to implement a piece of work from a spec or set of tickets. If it starts on the default branch, it creates a new branch for the work. When done, it runs `apply-coding-taste`, then `code-review`, fixes the findings, runs `apply-coding-taste` again over the fixes, and runs the full test suite one more time. |
| `implement-spec` | Run `/implement-spec` to implement the output of `/to-spec` and `/to-tickets`. When all tickets are done, it runs `apply-coding-taste`, then `code-review`, fixes the findings, runs `apply-coding-taste` again over the fixes, and runs the full test suite one more time. If the run uses a PR, it then updates the PR body, comments the review reports and marks the PR ready. |
| `reproduce-bug` | Run `/reproduce-bug <report>` to turn a bug report in any format into a minimal failing test. A UI bug starts with a Playwright CLI script that reproduces it in the browser (`repro-<name>.sh`). An API bug starts with an integration test. From there it drills down to the lowest level that still fails. It doesn't fix the bug or install tools. Written for React and ASP.NET apps. Before the first test it loads `dotnet-testing` or `frontend-testing` for the stack, or `test-data` if that skill isn't installed. UI bugs need [Playwright CLI](https://playwright.dev/agent-cli/introduction), and use its `playwright-cli` skill if it is installed. Install that skill with `playwright-cli install --skills`, not APM, so it matches the CLI version. |
| `tdd` | Test-driven development for features and bug fixes: a red → green loop with the failing test first. It uses the seams from the spec or the existing tests, and asks you to confirm new or unclear ones. Refactoring is left to review. |
| `test-data` | Rules for the values used in tests, in any language: distinctive non-default values that cannot make a test pass by coincidence, people from the Alice and Bob cast, and emails at reserved domains such as `example.com`. Also says where an expected value comes from: a value the test put in is asserted through the input, a value the code derives is a literal, a value that many tests share is a constant that the test file declares, and a constant from production code may set up a test only when the test claims nothing about its value. `dotnet-testing` and `frontend-testing` follow it. |
| `apply-coding-taste` | Applies my personal preferences to a git range or to files, in two deferred passes that make their own commits. It needs a clean working tree. First, the approach pass applies approach rules (e.g. validated options and verifying dependencies at startup in ASP.NET; rich entities, `UnreachableException` for states only a bug can cause and Serilog message templates in C#; parameterized raw SQL in EF Core; the simplest state that works in React; semantic color tokens and sufficient contrast in UI code) and checks that the tests still pass. Where an approach rule disagrees with the spec or ticket, the pass follows the spec or ticket and reports the conflict. Then the style pass makes mechanical fixes only: it applies the style rules (e.g. `record` DTOs, `IEntityTypeConfiguration<T>` classes, shared settings in `Directory.Build.props`, and the `akilin.Utils` helpers in repos that reference that package) and, in repos with `format.sh`, fixes what that script reports. If the repo has a `CODING_STANDARDS.md`, the style pass also applies the deferred rules that it points to. It stops and reports when it can't fix a finding. If the scope has only Markdown files, the skill skips both passes. `implement` and `implement-spec` run it before `code-review`, so preferences never come up in review, and again over the review fixes. |
| `code-review` | Reviews changes since a commit, branch or tag, including uncommitted work, along three axes: the repo's coding standards plus a baseline of Fowler code smells, the originating ticket or spec, and the tests (behavior without a test, tests that would still pass if the behavior broke, tests at the wrong level). It follows `CODING_STANDARDS.md` to the deferred rules of the repo. It only reports findings. To check the tests, it breaks production code for a moment, runs the tests and undoes the edit. |
| `retro` | Run `/retro` to hold a retrospective on a coding session. It also looks for rules in the wrong phase: a deferred rule that should be upfront, or the reverse. It proposes new deferred rules of one repo for `docs/coding-standards/`. |

**Instructions** (install path: `akilin/agents/instructions/engineering/<name>.instructions.md`)

| Name | Applies to | What it covers |
|---|---|---|
| `code-comments` | `**` (every file) | When to write a code comment: almost never, and only for a "why" the code cannot express. No doc comments outside a published library's public API. |
| `tdd` | `**` (every file) | TDD by default for features and bug fixes: a failing test first, a regression test for a bug. Loads the `tdd` skill before the code is written, and before a test is added for existing code. Lists the exceptions, such as prototypes, refactors and changes with no logic to test. |
| `redesign-from-first-principles` | `**` (every file) | When a new requirement does not fit the design, rework the design as if the requirement had been there from the start, instead of bolting it on. Small additions that already fit stay small, and the rule does not widen the task's scope. Adapted from [pstack](#credits). |
| `minimize-the-diff` | `**` (every file) | Make the smallest change that solves the problem: prefer deletion, no speculative abstractions, no unrelated edits. Not by skipping tests, patching symptoms or hurting readability. Adapted from [pstack](#credits)'s Laziness Protocol. |

### dotnet pack

`akilin/agents/packs/dotnet` installs all of the items below.

> [!NOTE]
> This pack assumes my own conventions: central package management via `Directory.Packages.props` in multi-project solutions, shared settings in `Directory.Build.props`, a `$(RepoRoot)` MSBuild property for project references, NodaTime for dates and times (BCL types at library boundaries), EF Core with `ClientNoAction` as the default delete behaviour, and xUnit, Moq and FluentAssertions-style assertions for tests. It also assumes the build setup of the `setup-dotnet-essentials` skill in `akilin/demo-app`: central package management, and the shared `Linting.props` with the ban files `BannedSymbols.txt` and `BannedSymbols.Deferred.txt`. The pack repeats a rule that the build reports only when a fix after implementation would waste work, or when the mistake is common and its check must stop the implementer.

**Skills** (install path: `akilin/agents/skills/dotnet/<name>`)

| Name | What it does |
|---|---|
| `dotnet-testing` | Writes and reviews .NET unit and integration tests: test level selection, naming, file structure, test doubles, test data and assertions. Follows `test-data` from the engineering pack, which this pack installs. |

**Instructions** (install path: `akilin/agents/instructions/dotnet/<name>.instructions.md`)

| Name | Applies to | What it covers |
|---|---|---|
| `dotnet-aspnet` | `**/*.cs` | API endpoints accept and return DTOs, never entities. |
| `dotnet-csharp` | `**/*.cs` | NodaTime types for dates and times by default; BCL types where a library requires them. No null-forgiving operator (`!`) in production code: use a validation guard for input, and an `if` guard that throws `UnreachableException` for a bug. Allowed in tests, on `DbSet` properties and in lambdas that EF Core translates. Entities validate their own data. No `CancellationToken` in services, repositories and endpoint handlers, except in long-running work. |
| `dotnet-efcore` | `**/*.cs` | Explicit `Cascade`/`SetNull` over a `ClientNoAction` default. Only CS8618 disabled around the private constructor that EF needs. |
| `dotnet-testing` | `**` (every file) | Load the `dotnet-testing` skill before writing, changing or reviewing C# tests, also when `tdd` is already loaded. Unit tests by default; integration tests only to check how the code works with a real database, another external system or the ASP.NET Core pipeline. |

The pack also installs the whole [engineering pack](#engineering-pack), and through it the [general pack](#general-pack).

### frontend pack

`akilin/agents/packs/frontend` installs all of the items below.

> [!NOTE]
> This pack is for React web apps, not React Native. It assumes Vitest, React Testing Library with `user-event` in jsdom, MSW and Playwright for tests, and a backend that E2E tests can run against. It also assumes the shared `oxlint.config.ts`, which `/sync-configs` of the engineering pack adds. The pack repeats a rule that the lint reports only when a fix after implementation would waste work, or when the mistake is common and its check must stop the implementer.

**Skills** (install path: `akilin/agents/skills/frontend/<name>`)

| Name | What it does |
|---|---|
| `frontend-testing` | Writes and reviews tests for React web apps: unit tests, component tests with the network faked by MSW, and Playwright E2E tests against the real backend. Covers test level selection (E2E only for a happy path per endpoint, behavior that needs a real browser or backend, and code wired once for the whole app), naming, file structure, helpers, fakes, test data and assertions. Has extra rules for apps that use `@akilin/api-kit`. Follows `test-data` from the engineering pack, which this pack installs. |

**Instructions** (install path: `akilin/agents/instructions/frontend/<name>.instructions.md`)

| Name | Applies to | What it covers |
|---|---|---|
| `frontend-testing` | `**` (every file) | Load the `frontend-testing` skill before writing, changing or reviewing React web app tests, also when `tdd` is already loaded. Component and unit tests by default; Playwright E2E tests only to check a happy path for each API endpoint the UI calls, behavior that needs a real browser or backend, or code wired once for the whole app. |

The pack also installs the whole [engineering pack](#engineering-pack), and through it the [general pack](#general-pack).

### Standalone skills

These are not part of any pack. Install them by path.

| Name | What it does | Install path |
|---|---|---|
| `jira` | Loads a Jira ticket (fields, comments, linked items, attachments) or lists current-sprint tickets assigned to you or unassigned, via the Atlassian CLI (`acli`). Triggers when you name a ticket key such as `PROJ-123`; it is not a `/` command. Needs `acli` installed and logged in. | `akilin/agents/skills/misc/jira` |

## Credits

Most if not all of the skills in the `general` and `engineering` packs are adapted from [mattpocock/skills](https://github.com/mattpocock/skills) (MIT). Go explore that repo; it's well worth it. Matt's skills are small, sharp and easy to edit. Each targets a real way agents go wrong (misread requirements, no feedback loop, a slowly rotting codebase) without burying you in process, and you stay in control throughout.

Some of the instructions/skills are adapted from [pstack](https://github.com/cursor/plugins/tree/main/pstack) by Lauren Tan (MIT). It's another one well worth exploring, especially its principles: short rules, one idea each. They push agents to go deep first and write less, but better, code.

## License

[MIT](LICENCE). Skills and instructions adapted from elsewhere keep their original license; see [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES).
