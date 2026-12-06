---
name: reproduce-bug
description: "Reproduce a reported bug and narrow it down to a failing test at the lowest level where the bug still happens. Takes a bug report in any format."
disable-model-invocation: true
---

# Reproduce a bug

Turn a bug report into a failing test a developer can run, debug and fix. Confirm the bug where the report says it happens, then move down one level at a time (e.g. browser → API test → unit test) to the lowest level where it still happens. Don't fix the bug.

For a browser bug, also give the developer a way to see the bug as the user sees it. The test shows where the code is wrong. It doesn't show what the user saw. So hand over an open browser one click away from the bug, and a script that rebuilds it (step 5).

Rules:
- If a tool you need is missing, stop and ask the user to fix the environment, usually the devcontainer. Don't install it or use a substitute.
- Never connect to a remote environment without explicit permission.
- Use database clients (`psql`, `sqlcmd`, `mysql`) only on a local database: `localhost`, `127.0.0.1` or a devcontainer service. Never point them at anything else, not even to read.
- HAR files, logs and screenshots from the user can contain tokens, cookies and personal data. Don't copy them into tests, saved responses or scripts. Remove the secrets or replace them with fake values.

## 1. Read the report

Find the symptom, the steps, the context (browser, role, data, locale) and the expected result. If there's no symptom you can observe, ask for one. Fill other gaps with your best guess and note it as an assumption.

Note the commit you reproduce on (`git rev-parse --short HEAD`). If the report names a version or build, compare it with your checkout. If the bug doesn't happen, it may already be fixed.

## 2. Reproduce it where the report says

Check if the app is already running. If not, start it the way the project documents it. Follow the steps where the user saw the bug and capture the exact symptom. A different error is not their bug.

For a browser bug, use Playwright CLI (`playwright-cli --help`). Always pass `--browser`: without it, the CLI uses branded Google Chrome, which is often not installed. Use `--browser=chromium` (Chrome for Testing) by default, `firefox`, or `webkit` (Safari). Use `chrome` or `msedge` only if the report names that browser and it's installed. For a phone, add `--device="iPhone 15"`. Follow the steps up to the action that triggers the bug. Stop there: this is the one-click state. The right user is logged in, the right data exists, the right page is open, and only the action is left. Think of it as a test that a person finishes. The one-click state is the arrange part, the action is the act part (person clicks the button etc), and what the user sees is the assert part. Write down each step it took. Step 5 needs them. Take the action, then check the page, `console` and `requests`.

For another entry point (background job, message handler, CLI, migration, library call), trigger it the way the report describes and capture the symptom: the output, the logged error or the wrong data.

If it doesn't happen, rebuild the user's conditions (role, data, locale, feature flags). If it still doesn't, say what you tried and ask for something specific: a HAR file, logs with a request ID, record IDs.

If the behaviour matches what the code means to do, a spec or an ADR, stop. Report that it may not be a bug, with the evidence. Don't write a test for behaviour the team doesn't want.

## 3. Write the tests

Use these rules for every test you write in step 4:

- Follow the existing tests at that level, and run them the way the repo says, e.g. `./test.sh` in `AGENTS.md`. If there's a testing skill for the stack, e.g. `dotnet-testing`, load it.
- Assert the correct behaviour and name the test after it in the project's style: `Calculate_WithEmptyDiscountList_ReturnsTotal`, not `Calculate_WithEmptyDiscountList_Throws`. If the report doesn't give the correct result, use the success result, or a clear 4xx for bad input. Note that as an assumption.
- Make it deterministic: fix the clock and seeds, and build the data in the test.
- If it fails only sometimes, find the hidden condition and make it explicit. If you can't, give the failure rate over about 50 runs and a command that repeats the test. Don't add retries.
- Make sure it fails for the bug, not for a setup error. Read the failure output, not only the exit code. The same symptom means the same exception type and message, or the same wrong value, from the same code path.

## 4. Go down

Find the side. A wrong server response means an API bug: save the request. Correct responses with a broken UI mean a UI bug: save the responses for the tests.

Write a test one level lower and check that it fails with the same symptom. If it does, delete the higher test and go on. If not, keep the higher one and stop.

At each level, reduce the test to the minimal failing case:
- Remove setup code, config and mocks that the bug doesn't need.
- Make the input the smallest example that still fails.
- Remove every step, field and piece of data the test doesn't need to fail.

What's left is what the bug needs. A minimal test makes the root cause obvious. It also stops the developer from fixing a symptom instead of the cause.

Levels for a UI bug, below the browser session:
1. **E2E test**, only if nothing lower reproduces the bug. If the project has no e2e tests, ask before you add them.
2. **Component test**, with the network mocked the way the project does and the saved responses.
3. **Unit test** for a function, hook or piece of state logic.

You've gone too low if the bug needs routing, real layout, focus or timing, or several components, and the test fails only when you fake them.

Levels for an API bug, or a bug from another entry point:
1. **Integration test** through the project's test host or the entry point, with a real database.
2. **Unit test** for logic that doesn't touch anything outside the process (database, HTTP, mail, message queues, file storage, etc).

You can confirm the root cause with a temporary patch: the test passes with it, then you revert it. Never leave the patch in. If you don't do this, mark the root cause in the report as a guess.

## 5. Write the setup script (browser bugs)

The developer wants to see the bug the way the user saw it: click the button, see the broken page, and open the devtools. They may also want to try a different value or a different order of steps. Your browser session from step 2 is gone after you take the action, and the action often changes the data. For example, the order is now submitted. So give them a script that puts a fresh browser in the one-click state, as many times as they want.

Write `repro-<name>.sh` at the repo root. It rebuilds the one-click state:

1. Exit with an error if the base URL isn't `localhost` or `127.0.0.1`.
2. If the app isn't running, print the start command and exit.
3. Create the data through the API with `curl`. Add a unique suffix per run, e.g. `repro-user-$(date +%s)`, so that each run gets data the bug hasn't touched yet.
4. Log in and open the page in a named session (`-s=repro-<name>`) with the same `--browser` and `--idle-timeout=0`. Headless sessions close after one hour without a command if you don't set `--idle-timeout=0`. Use selectors, not snapshot refs, because refs change from run to run.
5. Print the login, the action and the symptom. If the symptom shows only in the console, say to run `playwright-cli -s=repro-<name> console`.
6. Run `playwright-cli show --port=0 --host=127.0.0.1` as the last command. This opens the Playwright dashboard, where the developer sees the live page and clicks in it. It blocks and prints `Listening on http://127.0.0.1:<port>`. Without `--host`, VS Code can't forward the port.

Write to the database only for state the API can't create. Use its CLI (`psql`, `sqlcmd`, `mysql`) and its environment variables (`PG*`, `SQLCMD*`). The values are in the project's dev config.

Run the script, take the action and confirm the symptom. Then run it again in the background, so the session you hand over is fresh and one click from the bug. Read the dashboard link from its output.

## 6. Clean up

Remove temporary logs, scratch files, replaced tests and `.playwright-cli/`. That folder holds only page snapshots, so removing it doesn't affect the open session. Leave the test uncommitted and not skipped.

## 7. Report

- **Run it**: the test command and the failure part of its output.
- **Click it** (browser bugs): the dashboard link, the action to take, what you'll see, and `./repro-<name>.sh` to rebuild it.
- **How you got there**: e.g. "browser → `POST /orders` returns 500 → `OrderPricing.Calculate` throws on an empty discount list". Say if the root cause is confirmed with a patch or a guess.
- **What the bug needs**.
- **Commit**: the commit you reproduced on.
- **Assumptions** and **not checked**.
- **Left behind**: data you created, and how to stop the browser session and the dashboard (`playwright-cli -s=repro-<name> close`, `playwright-cli show --kill`).

End with: "To fix it, run `/tdd` and use this test as the first failing test."
