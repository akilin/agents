---
name: reproduce-bug
description: "Reproduce a reported bug and narrow it down to a failing test at the lowest level where the bug still happens. Takes a bug report in any format."
disable-model-invocation: true
---

# Reproduce a bug

Turn a bug report into a failing test a developer can run, debug and fix. Confirm the bug where the report says it happens, then move down one level at a time (e.g. browser → API test → unit test) to the lowest level where it still happens. Don't fix the bug.

Rules:
- If a tool you need is missing, stop and ask the user to fix the environment, usually the devcontainer. Don't install it or use a substitute.
- Never connect to a deployed environment without explicit permission.
- Use database clients (`psql`, `sqlcmd`, `mysql`) only on a local database: `localhost`, `127.0.0.1` or a devcontainer service. Never point them at anything else, not even to read.

## 1. Read the report

Find the symptom, the steps, the context (browser, role, data, locale) and the expected result. If there's no symptom you can observe, ask for one. Fill other gaps with your best guess and note it as an assumption.

## 2. Reproduce it where the report says

Start the app the way the project documents it. Follow the steps where the user saw the bug and capture the exact symptom. A different error is not their bug.

For a browser bug, use Playwright CLI (`playwright-cli --help`). Open the browser the report names: `--browser=chromium`, `firefox` or `webkit` (Safari). Default to `chromium`. For a phone, add `--device="iPhone 15"`. Follow the steps up to the action that triggers the bug. This is the one-click state. Take the action, then check the page, `console` and `requests`.

If it doesn't happen, rebuild the user's conditions (role, data, locale, feature flags). If it still doesn't, say what you tried and ask for something specific: a HAR file, logs with a request ID, record IDs.

## 3. Go down

Find the side. A wrong server response means an API bug: save the request. Correct responses with a broken UI mean a UI bug: save the responses for the tests.

Write a test one level lower and check that it fails with the same symptom. If it does, delete the higher test and go on. If not, keep the higher one and stop.

At each level, make the test as small as you can: remove every step, field and piece of data it doesn't need to fail. What's left is what the bug needs.

Levels for a UI bug, below the browser session:
1. **E2E test**, only if nothing lower reproduces the bug. If the project has no e2e tests, ask before you add them.
2. **Component test**, with the network mocked the way the project does and the saved responses.
3. **Unit test** for a function, hook or piece of state logic.

You've gone too low if the bug needs routing, real layout, focus or timing, or several components, and the test fails only when you fake them.

Levels for an API bug:
1. **Integration test** through the project's test host, with a real database.
2. **Unit test** for logic that doesn't touch anything outside the process (database, HTTP, mail, message queues, file storage, etc).

## 4. Write the test

- Follow the existing tests at that level, and run them the way the repo says, e.g. `./test.sh` in `AGENTS.md`. If there's a testing skill for the stack, e.g. `dotnet-testing`, load it.
- Assert the correct behaviour and name the test after it in the project's style: `Calculate_WithEmptyDiscountList_ReturnsTotal`, not `Calculate_WithEmptyDiscountList_Throws`. For a 500, that's usually a success or a clear 4xx.
- Make it deterministic: fix the clock and seeds, and build the data in the test.
- If it fails only sometimes, find the hidden condition and make it explicit. If you can't, give the failure rate over about 50 runs and a command that repeats the test. Don't add retries.

## 5. Write the setup script (browser bugs)

Write `repro-<name>.sh` at the repo root. It rebuilds the one-click state:

1. If the app isn't running, print the start command and exit.
2. Create the data through the API with `curl`. Add a unique suffix per run, e.g. `repro-user-$(date +%s)`.
3. Log in and open the page in a named session (`-s=repro-<name>`) with the same browser. Use selectors, not snapshot refs.
4. Print the login, the action and the symptom. If the symptom shows only in the console, say to run `playwright-cli -s=repro-<name> console`.
5. Run `playwright-cli show --port=<port> --host=127.0.0.1`. Without `--host`, VS Code can't forward the port.

Write to the database only for state the API can't create. Use its CLI (`psql`, `sqlcmd`, `mysql`) and its environment variables (`PG*`, `SQLCMD*`). The values are in the project's dev config. 

Run the script, take the action and confirm the symptom. Then run it again in the background, so the session you hand over is fresh and one click from the bug.

## 6. Clean up

Remove temporary logs, scratch files, replaced tests and `.playwright-cli/`. Leave the test uncommitted and not skipped.

## 7. Report

- **Run it**: the test command and its output.
- **Click it** (browser bugs): the dashboard link, the action to take, what you'll see, and `./repro-<name>.sh` to rebuild it.
- **How you got there**: e.g. "browser → `POST /orders` returns 500 → `OrderPricing.Calculate` throws on an empty discount list".
- **What the bug needs**.
- **Assumptions** and **not checked**.
- **Left behind**: data you created, and how to stop the browser session.

End with: "To fix it, run `/tdd` and use this test as the first failing test."
