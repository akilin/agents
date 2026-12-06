# React frontend

## Reproducing in the browser

Use any browser automation tool you have (a Playwright CLI/MCP server, Claude in Chrome). Capture the console and network as well as the screen. Use the dev server so stack traces point at source.

With no browser tool, write a short Playwright script that follows the steps, logs `console`, `pageerror` and non-2xx `response` events, and takes a screenshot. Put it where the project's Playwright can run it, and delete it at cleanup.

## Which side?

Look at the requests around the failure. A failed or wrong response: save it and read the backend's stack file. All responses correct: save them, the lower tests replay them.

## Levels

1. **Playwright e2e** against the running app, using the project's config, fixtures and login helpers. If the bug needs a real browser but the backend state is hard to set up, serve the saved responses with `page.route`, but only if the project's e2e tests already mock the API that way.
2. **Component test** with the project's runner (Vitest or Jest) and React Testing Library. Mock the network the way the project does, e.g. MSW.
3. **Unit test** when the wrong value comes from a plain function, hook, reducer or selector.

If the project has no Playwright, don't add it unasked. Confirm the bug with your script and try a component test. If that doesn't reproduce it, ask.

## Signs you've gone too low

The bug depends on routing or page changes, real browser behaviour (layout, focus, scrolling, event timing), several components together, or the timing of real responses, and the lower test only fails if you fake it.

## Running tests

Use the `package.json` scripts and run only the one test.
