---
name: reproduce-bug
description: "Reproduce a reported bug and narrow it down to a failing test at the lowest level where the bug still happens. Takes a bug report in any format."
disable-model-invocation: true
---

# Reproduce a bug

Turn a bug report into a minimal failing test. Start where the user saw the bug, then drill down to the code that causes it. Don't fix the bug.

Work only against the local app and a local database. If a tool is missing, ask the user to add it. Don't install it or work around it.

Before you write the first test, load the testing skill for its stack: `dotnet-testing` for C#, `frontend-testing` for a React app. If that skill isn't installed, load `test-data`. This skill decides the level of each test and which tests to keep. The testing skill covers the rest: naming, file structure, helpers, test doubles, test data and assertions.

## 1. Reproduce it at the entry point

**UI bug**: write a Playwright CLI script, `repro-<name>.sh`, that creates the data it needs, logs in and follows the reported steps until the bug shows. Use the `playwright-cli` skill (if present) for the commands. Start the browser with `playwright-cli open --browser=chromium`, because plain `open` needs branded Chrome. If the report names another browser, use that one instead. Use selectors, not snapshot refs, because refs change between runs. Playwright can't drive a native React Native app: use its web build if it has one, otherwise start with a component test.

**API bug**: skip the browser. Start with an integration test that sends the reported request through `WebApplicationFactory`.

**Anything else**, e.g. a background job: start with an integration test that triggers it.

You must see the reported symptom. A different error is a different bug. If you can't reproduce it, say what you tried and ask for the one thing that would help most, e.g. a HAR file, logs or the record's data. If the behaviour looks intended, stop and say why.

## 2. Drill down

For a UI bug, look at the network requests and the console to find the side:

- **The request is right but the response is wrong**: it's an API bug. Save the request for the API integration test.
- **The request is wrong, or the response is right but the page is wrong**: it's a UI bug. Save the responses for the component test.

Move down the levels below one at a time. At each level, write a test and run it:
- **It fails with the same symptom**: delete the test from the level above, then repeat one level lower.
- **It passes, or fails for another reason you can't fix in the test**: delete it and keep the test from the level above. That is the lowest level.

Stop when there is no lower level. Always keep the original Playwright script.

Levels for a UI bug, below the script:
1. **Playwright E2E test**. Skip it at first, because the script already shows the bug in the browser. Come back and write it if the component test can't reproduce the bug. If the project has no E2E tests, ask before you add them.
2. **React component test**, with the network mocked the way the project does and the saved responses.
3. **Unit test** for a function, hook or piece of state logic.

Levels for an API bug, or a bug from another entry point:
1. **Integration test** through `WebApplicationFactory` or the entry point, with a real database.
2. **Unit test** for logic that doesn't touch anything outside the process (database, HTTP, mail, message queues, file storage, etc).

Every test you write:
- asserts the correct behaviour, so it passes once the bug is fixed
- fails with the reported symptom, not a setup error
- has no real tokens or personal data from the report. Replace them with values that follow `test-data`.
- follows the repo's existing tests and the testing skill you loaded.

Once you're at the lowest level, reduce the test to the minimal failing case. Do it earlier only if you can't tell where to go next:
- Remove setup code, config and mocks that the bug doesn't need.
- Make the input the smallest example that still fails.
- Remove every step, field and piece of data the test doesn't need to fail.

What's left is what the bug needs. A minimal test makes the root cause obvious. It also stops the developer from fixing a symptom instead of the cause.

You can confirm the root cause with a temporary patch: the test passes with it, then you revert it. Never leave the patch in. If you don't do this, mark the root cause in the report as a guess.

## 3. Report

Leave the test and the script uncommitted, and remove everything else you created. Then report in a few lines:

- the command that runs the test, and how it fails
- the path from symptom to cause, e.g. "Submit button → `POST /orders` returns 500 → `OrderPricing.Calculate` throws on an empty discount list". Say if the cause is confirmed with a patch or a guess.
- for a UI bug, the command that runs the script
- anything you assumed
