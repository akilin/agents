---
name: reproduce-bug
description: "Reproduce a reported bug and narrow it down to a failing test at the lowest level where the bug still happens. Takes a bug report in any format."
disable-model-invocation: true
---

# Reproduce a bug

Turn a bug report into a failing test a developer can run, debug and fix. Confirm the bug where the report says it happens, then move down one level at a time (e.g. browser → API test → unit test) until you reach the lowest level where it still happens. Stop there.

Don't fix the bug or change production code, even when the cause looks obvious.

The steps are the same for any stack. Read a stack file only when you start working in that layer: [browser.md](browser.md) for a bug seen in the browser, [react.md](react.md) for a React frontend, [aspnet.md](aspnet.md) for an ASP.NET backend. For other stacks, follow the project's existing tests and tooling.

**Missing tools.** If you need a tool that isn't available, stop. This covers the tools this skill names (`playwright-cli`, `curl`, `psql`, `sqlcmd`, `mysql`) and the ones the project needs to start the app or run tests. Tell the user what's missing and ask them to fix the environment, usually in the devcontainer setup. Don't install it yourself, and don't work around it with a different tool.

**Keep secrets out.** Reports, logs and captured requests often hold tokens, cookies and personal data. Write `<REDACTED>` in their place in chat and in the test, pass credentials through environment variables, and quote only the lines that matter. If the redacted output isn't enough to tell what's wrong, say so and ask the user.

## 1. Read the report

Pull out the symptom (what the user saw go wrong), the steps, where it happened, the context (browser, role, data, time, locale) and what should have happened instead.

If there's no symptom you can observe ("the site feels weird"), ask for one before anything else. Without it you can't tell their bug from a different one. Otherwise don't wait: fill the gaps with your best guess and note each one as an assumption for the report.

## 2. Reproduce it where the report says

Start the app the way the project says to (`README.md`, `AGENTS.md`/`CLAUDE.md`, `docker-compose.yml`, `package.json` scripts, `launchSettings.json`). If there's no clear way, ask once.

Follow the steps where the user saw the bug: the browser (read [browser.md](browser.md)), an HTTP call, a command. Capture the exact symptom: error text, console output, failed requests, the wrong value. A different error nearby is not their bug. Note it and keep looking.

If it doesn't happen locally, it's often the data. Rebuild the conditions from clues in the report (role, data shape, locale, time zone, feature flags) and from differences between local and deployed config. Never connect to a deployed environment without explicit permission. If it still doesn't happen, stop, say what you tried, and ask for something specific: a redacted HAR file, a log excerpt with timestamp and request ID, record IDs, the user's role, a screen recording.

## 3. Go down one level at a time

Work out the side first. A wrong server response (error status, wrong or missing data) means the backend: save the request to replay it. Correct responses with a broken UI mean the frontend.

Step 2 already confirmed the bug at the top level. Write a test one level lower and watch it fail with the user's symptom. Keep going down: when a lower test fails with the same symptom, delete the higher one. When it doesn't, keep the higher one and stop. For a browser bug, the browser session is the top level, so you don't write a Playwright e2e test unless no lower level reproduces the bug. A test that fails for a different reason, or only with setup the real code never runs, proves nothing. The stack files list the usual levels and the signs you've gone too low.

Read as much code as you need to find the next level, but don't build a theory of the root cause.

At each level, cut the test down: remove one step, field, row or config value at a time and keep the cut if it still fails. Whatever is left when nothing more can go is what the bug needs.

If you need temporary logs, tag each one with a unique prefix like `[REPRO-a4f2]` so one grep removes them all.

## 4. Write the test

- Copy the structure, naming, helpers and fixtures of existing tests at that level.
- Assert the correct behaviour, so the test passes once the bug is fixed, and name it that way in the project's naming pattern: `Calculate_WithEmptyDiscountList_ReturnsTotal`, not `Calculate_WithEmptyDiscountList_Throws`. If what should happen is unclear, pick the most likely result and note it as an assumption.
- Assert on the specific thing the user saw, not just "doesn't throw".
- Fix the clock, seeds and ordering, and keep the network out where you can. Build the data in the test, never from production.
- Read the failure message. A compile error, missing setup or wrong selector is not a reproduction.

**If it fails only sometimes**, run it about 10 times. Look for the hidden condition (timing, request order, data, clock, cache, parallel tests) and make it explicit, so it fails every run. If you can't, measure the failure rate over about 50 runs and give a command that repeats the test. Never put retries or loops inside the test.

## 5. Clean up

Remove the tagged logs, scratch scripts and replaced higher-level tests, and revert local config changes. Leave the test uncommitted and not skipped: a skip marker hides the failure. `git status` should show only the test, its fixtures and, for a browser bug, the setup script.

For a browser bug, write and check the setup script described in [browser.md](browser.md), using what the bug needs from step 3. Leave its browser session and dashboard running in the one-click state, with the data it needs.

## 6. Report

Report in chat:

- **Run it**: one command that you ran, with its redacted output. It fails with the user's symptom, runs unattended and takes seconds.
- **Click it** (browser bugs): the dashboard link, the one action that triggers the bug and what the user should see. Then the command that rebuilds the state later (`./repro-<short-name>.sh`), and which data it creates in the database directly, and why.
- **How you got there**: e.g. "browser → `POST /orders` returns 500 → `OrderPricing.Calculate` throws when the discount list is empty".
- **What the bug needs**: what was left after cutting down.
- **Assumptions**, including any expected behaviour you picked.
- **Not checked**, and other problems you noticed.
- **Left behind**: anything you couldn't revert, such as rows in a local database, and how to stop the browser session and dashboard.
- **Partial reproduction**: the failure rate and repeat command, if it applies.

End with: "To fix it, run `/tdd` and use this test as the first failing test."
