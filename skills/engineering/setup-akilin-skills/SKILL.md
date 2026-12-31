---
name: setup-akilin-skills
description: "Configure this repo for the engineering skills: set up its issue tracker and domain doc layout, and add one test command with short output for .NET, Vitest and Playwright tests. Run once before first use of the other engineering skills."
disable-model-invocation: true
---

# Setup akilin's Skills

Scaffold the per-repo configuration that the engineering skills assume:

- **Issue tracker**: where issues live (GitHub by default; local markdown is also supported out of the box)
- **Domain docs**: where `GLOSSARY.md` and ADRs live, and the consumer rules for reading them
- **Test command** (repos with .NET, Vitest or Playwright tests): a root `test.sh` that agents run instead of `dotnet test`, `vitest` or `playwright test`, for a short command and short output

This is a prompt-driven skill, not a deterministic script. Explore, present what you found, confirm with the user, then write.

## Process

### 1. Explore

Look at the current repo to understand its starting state. Read whatever exists; don't assume:

- `git remote -v` and `.git/config`: is this a GitHub repo? Which one?
- `AGENTS.md` and `CLAUDE.md` at the repo root: does either exist? Is there already an `## Agent skills` section in either?
- `GLOSSARY.md` and `GLOSSARY-MAP.md` at the repo root, and the legacy `CONTEXT.md` / `CONTEXT-MAP.md`. If a legacy file exists and is a glossary of domain terms (not, say, the agent context file `CLAUDE.md` links to), offer to `git mv` it to its `GLOSSARY` name and rewrite those names in `docs/agents/domain.md`.
- `docs/adr/` and any `src/*/docs/adr/` directories
- `docs/agents/`: does this skill's prior output already exist?
- `.scratch/`: a sign that a local-markdown issue tracker convention is already in use
- .NET test signals: test projects (`.csproj` files that hold tests, not helper libraries such as `TestUtils` or `Fixtures`), and whether `global.json` sets `test.runner` to `Microsoft.Testing.Platform`
- Frontend test signals: each folder with a `package.json` that has `vitest` or `@playwright/test`, whether it uses pnpm, whether it has `oxlint` and `typescript`, and the `baseURL` in `playwright.config.ts`
- Whether a `test.sh` already exists at the repo root, and which test scripts `.sync-configs` lists
- Whether `.sync-configs` at the repo root lists `format.sh`
- [Bounded contexts](https://martinfowler.com/bliki/BoundedContext.html), in the DDD sense. Almost every repo has just one.

### 2. Present findings and ask

Summarise what's present and what's missing. Then take the sections in order. One section, one answer, then the next.

Lead each section with the recommended answer so the user can accept it in a word. Give a one-line explainer only when the choice genuinely branches; skip the section entirely when exploration already settled it.

**Section A: Issue tracker.**

> Explainer: The "issue tracker" is where issues live for this repo. Skills like `to-tickets` and `to-spec` read from and write to it. They need to know whether to call `gh issue create`, write a markdown file under `.scratch/`, or follow some other workflow you describe. Pick the place you actually track work for this repo.

Default posture: these skills were designed for GitHub. If a `git remote` points at GitHub, propose that. Otherwise (or if the user prefers), offer:

- **GitHub**: issues live in the repo's GitHub Issues (uses the `gh` CLI)
- **Local markdown**: issues live as files under `.scratch/<feature>/` in this repo (good for solo projects or repos without a remote)
- **Other** (Jira, Linear, etc.): ask the user to describe the workflow in one paragraph; the skill will record it as freeform prose

Record the choice in `docs/agents/issue-tracker.md`.

A GitHub tracker needs a reachable repo. When the user picks GitHub and no `git remote` points at GitHub, get the repo URL from them and wire it up (`git init` if needed, `git remote add origin <url>`) before going further. Done when `gh repo view` prints the project from inside this directory; if it can't, stop and tell the user what's missing.

**Section B: Domain docs.** Default to **single-context** (one `GLOSSARY.md` + `docs/adr/` at the repo root). This fits almost every repo; write it without asking.

Offer **multi-context** (a root `GLOSSARY-MAP.md` pointing to per-context `GLOSSARY.md` files) only when exploration found several bounded contexts. Then confirm which layout they want.

**Section C: Test command.** Skip this section without mentioning it when the repo has no .NET, Vitest or Playwright tests.

> Explainer: `test.sh` gives an agent one short command for every kind of test, and short output: nothing when the tests pass, and only the failures when they don't.

`test.sh` only routes a target to a script in `scripts/`. It holds the targets and the paths of the repo. The scripts are the same in every repo and come from the `sync-configs` skill:

| Tests | Script | Needs |
|---|---|---|
| .NET | `scripts/dotnet-test.sh` | the Microsoft.Testing.Platform runner in `global.json` |
| Vitest | `scripts/spa-test.sh` | pnpm, a Vitest that has the `agent` reporter, `oxlint` and `typescript`. A full run also runs `oxlint` and `tsc -b` |
| Playwright | `scripts/playwright-test.sh` | pnpm, and a `playwright.config.ts` that takes its `baseURL` from the `BASE_URL` environment variable |

If a need is missing, say so and leave out the targets of that script. Don't change the runner, the package manager or the config here. For a frontend without `oxlint` or `typescript`, also say that the repo can sync `spa-test.sh` with `/sync-configs`, delete the line of the missing tool as a local edit, and run this skill again. Then the tool is no longer a need. If no target is left, don't write `test.sh`, and move on: the rest of this section and the later parts about `test.sh` don't apply.

Otherwise propose the targets:

- **.NET**: one per test project. Use a short lowercase name that the agent will type. Use `unit`, `integration` and `e2e` where a project's name or folder says so. Derive the others from the project name.
- **Vitest**: `spa`, with the frontend folder.
- **Playwright**: `e2e`, with the frontend folder, the default `BASE_URL` and the URL that shows whether the app runs. Pick a URL that goes through the frontend to the API, such as `$BASE_URL/api/`, so that one request checks both. Without an API, use `$BASE_URL`.

Two targets can't have the same name. If a repo has two frontends, or .NET E2E tests next to Playwright, ask for the names.

If a root `test.sh` already exists:

- It has a `TEST_PROJECTS` block, or it calls `dotnet-test.sh`, `spa-test.sh` or `playwright-test.sh`: it is this skill's earlier output. Keep every target with its name, paths and URLs, and propose only the new ones. Say that the rest of the script will be refreshed from the template.
- It has neither: it is someone else's script. Ask before replacing it.

### 3. Confirm and edit

Show the user a draft of:

- The `## Agent skills` block to add to whichever of `CLAUDE.md` / `AGENTS.md` is being edited (see step 4 for selection rules)
- The contents of `docs/agents/issue-tracker.md` and `docs/agents/domain.md`
- The targets of `test.sh` with their paths, when Section C applies

Let them edit before writing.

### 4. Write

**Pick the file to edit:**

- If `CLAUDE.md` exists, edit it.
- Else if `AGENTS.md` exists, edit it.
- If neither exists, ask the user which one to create; don't pick for them.

Never create `AGENTS.md` when `CLAUDE.md` already exists (or vice versa); always edit the one that's already there.

If an `## Agent skills` block already exists in the chosen file, update its contents in-place rather than appending a duplicate. Don't overwrite user edits to the surrounding sections.

The block:

```markdown
## Agent skills

### Issue tracker

[one-line summary of where issues are tracked]. See `docs/agents/issue-tracker.md`.

### Domain docs

[one-line summary of layout: "single-context" or "multi-context"]. See `docs/agents/domain.md`.

### Running tests

Run tests with `./test.sh <target>` from the repo root. Without a filter, it runs the whole target. No output and exit code 0 mean every selected test passed.

- `./test.sh unit|integration [filter]`: .NET. `filter` is a fully qualified `Namespace.Class` or `Namespace.Class.Method`.
- `./test.sh spa [file filter] [test name]`: Vitest. The filters are plain text and match a part of the file path and of the test name. To filter only by name, pass `''` as the file filter.
- `./test.sh e2e [file filter] [test name]`: Playwright, with the same filters. Start the app first: [commands that start it].
```

Include `### Running tests` only when the repo has this skill's `test.sh` (Section C), with one line per script and the targets of that repo. If the file already tells agents to run `dotnet test`, `pnpm test` or `playwright test` for tests that now have a target, remove that text: an agent that calls the tool directly gets its long output. Keep the command of tests that have no target.

Then write the docs files using the seed templates in this skill folder as a starting point:

- [issue-tracker-github.md](./issue-tracker-github.md): GitHub issue tracker
- [issue-tracker-local.md](./issue-tracker-local.md): local-markdown issue tracker
- [domain.md](./domain.md): domain doc consumer rules + layout

For "other" issue trackers, write `docs/agents/issue-tracker.md` from scratch using the user's description.

**Test command** (only when Section C applies):

1. Add only the scripts that the confirmed targets need, with the script of the `sync-configs` skill, for example `bash <folder of the sync-configs skill>/sync-configs.sh scripts/dotnet-test.sh`. Skip a script that `.sync-configs` already lists: `/sync-configs` updates it. If the command stops because the repo already has the file, follow "Sync" in the `SKILL.md` of the `sync-configs` skill.
2. Copy [test.sh](./test.sh) from this skill folder to the repo root. Replace its targets and its usage lines with the confirmed targets. Change nothing else.
3. If you added `spa-test.sh` and `.sync-configs` lists no `oxlint.config.ts`, tell the user that a full run checks only the lint rules of the repo's own config, and that `/sync-configs <frontend folder>/oxlint.config.ts` adds the shared rules.
4. Follow the two steps of "Synced scripts" in the same `SKILL.md`, for `test.sh` and the added scripts: the executable bit and the LF line endings.
5. Run `./test.sh` with no arguments and check that the usage lists the targets. Then run the fastest target of each script once, usually `unit` and `spa`, and report the results. Don't start infrastructure or the app to run the others.

### 5. Done

Tell the user the setup is complete. Mention they can edit `docs/agents/*.md` directly later; re-running this skill is only necessary if they want to switch issue trackers, restart from scratch, or add a target to `test.sh`. `/sync-configs` updates the scripts in `scripts/`.

If the repo has `.csproj` files or a frontend, and `.sync-configs` doesn't list `format.sh`, tell the user to run `/sync-configs format.sh`. The style pass of `apply-coding-taste` runs this script to format the code and to report the deferred rules that the code breaks.
