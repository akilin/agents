# React frontend

## Levels

Below the browser, from highest to lowest:

1. **Component test** with the project's runner (Vitest or Jest) and React Testing Library. Mock the network the way the project does, e.g. MSW, with the responses you saved in the browser.
2. **Unit test** when the wrong value comes from a plain function, hook, reducer or selector.

If neither reproduces the bug, write a **Playwright e2e test** against the running app, using the project's config, fixtures and login helpers. If the backend state is hard to set up, serve the saved responses with `page.route`, but only if the project's e2e tests already mock the API that way. If the project has no Playwright, don't add it unasked: ask.

## Signs you've gone too low

The bug depends on routing or page changes, real browser behaviour (layout, focus, scrolling, event timing), several components together, or the timing of real responses, and the lower test only fails if you fake it.

## Running tests

Use the `package.json` scripts and run only the one test.
