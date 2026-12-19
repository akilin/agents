# Apps that use `@akilin/api-kit`

The kit's own `api-kit-ts-tests` instruction says **how** to fake the API: the MSW server in `test/server.ts`, the `problem(…)` helper for every error response, and never mocking `api`, `useApi` or `fetch`. Follow it; this file does not repeat it. If that instruction is not installed, follow the testing section of the kit's README.

This file says **what** to test at which level.

## Component tests of a feature

- Cover every handler the component registers on its own requests: `.on(code)`, `.onFieldError`, `.onStatus`, `.onAnyError`, `.finally`, and what `.onSuccess` does.
- One field-error test per form is enough, for a field that the form shows: the `.onFieldError` handler treats all these fields the same. Assert that the message shows at the named field.
- Do not test a field error that the form does not show. The app's form helper shows it in a toast, and the helper has its own tests.
- Do not test errors the component does not handle. They fall through to the policies in `api.ts`, which have their own tests.

```tsx
test('when the email is taken, shows the email-taken error', async () => {
  server.use(http.post('/api/users', () => problem(409, errorCodes.users.emailTaken)));

  await submitForm(happyPathInput);

  expect(await screen.findByRole('alert')).toHaveTextContent(`Email ${happyPathInput.email} is already taken`);
});
```

## E2E tests, once per app

Besides the happy path per endpoint, an app gets exactly these, each through one representative feature:
- **A field error reaches its input.** Submit one form that breaks a rule only the server checks, and assert that the message shows at the correct field. This proves the 422 and its `field` path against the real server.
- **An unhandled problem shows the default message.** Trigger one error that no call handles, e.g. open a record that no longer exists.
- **An expired session leads to the login page.** This also proves that the server answers 401, not a 302 redirect.

No E2E test for a 5xx or a network failure: the real backend cannot produce them on demand. The policy tests cover them.

No E2E test per error code. .NET tests prove that the server returns the code, the generated types carry it to the frontend, the kit proves that `problem(…)` equals the real response, and the component test proves the reaction on screen.
