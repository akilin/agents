---
description: Load the frontend-testing skill before working on React web app tests
applyTo: '**'
---
### Frontend tests
Before you write, change or review a test of a React web app, load the `frontend-testing` skill. Do this also when the `tdd` skill is already loaded. `tdd` covers the loop, and `frontend-testing` covers the test itself.

Default to component tests, and to unit tests for logic without UI. Write a Playwright end-to-end (E2E) test only to check what those can't:
- a happy path for each API endpoint the UI calls. Component tests fake the network, so they can't prove the route or the response shape
- behavior that needs a real browser or backend
- code wired once for the whole app
