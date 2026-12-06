---
name: reproduce-bug
description: "Reproduce a reported bug and narrow it down to a failing test at the lowest level where the bug still happens. Takes a bug report in any format."
disable-model-invocation: true
---

# Reproduce a bug

Turn a bug report into a failing test a developer can run, debug and fix. Confirm the bug where the report says it happens, then move down one level at a time (e.g. browser → API test → unit test) to the lowest level where it still happens. Don't fix the bug.

Read the stack notes when you reach that layer: [browser.md](browser.md), [react.md](react.md), [aspnet.md](aspnet.md). For other stacks, follow the project's existing tests.

Rules:
- If a tool you need is missing, stop and ask the user to fix the environment, usually the devcontainer. Don't install it or use a substitute.

- Don't connect to a deployed environment without permission.

## 1. Read the report

Find the symptom, the steps, the context (browser, role, data, locale) and the expected result. If there's no symptom you can observe, ask for one. Fill other gaps with your best guess and note it as an assumption.

## 2. Reproduce it where the report says

Start the app the way the project documents it. Follow the steps where the user saw the bug and capture the exact symptom. A different error is not their bug.

If it doesn't happen, rebuild the user's conditions (role, data, locale, feature flags). If it still doesn't, say what you tried and ask for something specific: a HAR file, logs with a request ID, record IDs.

## 3. Go down

Find the side. A wrong server response means the backend. Correct responses with a broken UI mean the frontend.

Write a test one level lower and check that it fails with the same symptom. If it does, delete the higher test and go on. If not, keep the higher one and stop. The browser session counts as the top level: write a Playwright e2e test only if nothing lower reproduces the bug.

At each level, make the test as small as you can: remove every step, field and piece of data it doesn't need to fail. What's left is what the bug needs.

## 4. Write the test

- Follow the existing tests at that level.
- Assert the correct behaviour and name the test after it: `Calculate_WithEmptyDiscountList_ReturnsTotal`, not `Calculate_WithEmptyDiscountList_Throws`.
- Make it deterministic: fix the clock and seeds, and build the data in the test.
- If it fails only sometimes, find the hidden condition and make it explicit. If you can't, give the failure rate over about 50 runs and a command that repeats the test. Don't add retries.

## 5. Clean up

Remove temporary logs, scratch files and replaced tests. Leave the test uncommitted and not skipped.

For a browser bug, write the setup script from [browser.md](browser.md) and leave its session one click from the bug.

## 6. Report

- **Run it**: the test command and its output.
- **Click it** (browser bugs): the dashboard link, the action to take, what you'll see, and `./repro-<name>.sh` to rebuild it.
- **How you got there**: e.g. "browser → `POST /orders` returns 500 → `OrderPricing.Calculate` throws on an empty discount list".
- **What the bug needs**.
- **Assumptions** and **not checked**.
- **Left behind**: data you created, and how to stop the browser session.

End with: "To fix it, run `/tdd` and use this test as the first failing test."
