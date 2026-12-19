---
name: frontend-testing
description: Writes and reviews tests for React web apps. Unit tests, component tests with React Testing Library and Playwright E2E tests. Test level selection, naming, file structure, helpers, fakes, test data and assertions. Use when adding, changing, or reviewing tests in TypeScript React web apps, or when the user asks for tests for a frontend feature or bug fix.
---

# Frontend testing

For React web apps tested with Vitest, React Testing Library, MSW and Playwright. If the repo lacks one of these tools, ask the user before adding it.

- Before writing or reviewing tests, load the `test-data` skill.
- Before writing or reviewing unit or component tests, read [component-tests.md](component-tests.md).
- Before writing or reviewing playwright E2E tests, read [e2e-tests.md](e2e-tests.md).
- If `package.json` lists `@akilin/api-kit`, also read [api-kit.md](api-kit.md).
- Before writing a test, read the helpers that the app's tests already share (`src/test/`, `e2e/utils/`). Do not write by hand what one of them already does, and do not add a second helper for it.

## Core Rules

- Never weaken, skip, or delete a test, or change its expected values, to make a failing test pass without the user's confirmation.
- Never disable parallelization or add retries to hide flakiness.
- Coverage is not a goal. Don't add tests just to raise it.

## Test Behavior, Not Implementation

A test is a claim about what users of the code can observe through its interface: return values, errors, state they can read back, and effects on outside systems. For a component, the interface is the screen: what the user sees and what the user can do. Component state, hook internals, props passed to children and call order are implementation.

## Test Type Selection

Test at the lowest level that can verify the behavior:
- **Unit tests** (plain TypeScript, no React, no DOM): logic with many input combinations, such as parsers, formatters, calculations, validation schemas and reducers.
- **Component tests** (React Testing Library in jsdom, network faked with MSW): everything a user can see and do in a feature, including in-app navigation and every error and edge case.
- **E2E tests** (Playwright against the real frontend, API and database, never with `page.route` mocks): only what the three rules below name.

### What gets an E2E test

1. **A happy path per endpoint.** At least one happy-path E2E test exercises each API endpoint the frontend calls. Write the tests as user flows. One flow can cover several endpoints: "create a group, then see it in the list" covers the `POST` and the `GET`. This proves what the MSW handlers only assume: the route and the shape of the response. When a change makes the frontend call an endpoint that no E2E test covers, add a flow or extend an existing one.
2. **Behavior that needs the real thing.** A behavior gets an E2E test when it needs a real browser or the real backend to happen at all: file upload and download, behavior that depends on layout, browser features jsdom lacks.
3. **Wired once, tested once.** Code that the app wires in one place and every feature then uses gets one E2E test, through one representative feature. Other features cover their use of it with component tests. E.g.:
   - a deep link survives a full page reload (the server's fallback to `index.html`);
   - a validation error from the real server appears at the correct form field: test one form, not every form;
   - an expired session leads to the login page;
   - the login flow itself.

Do not add an E2E test for behavior that a component test can verify. Before you add one, name which of the three rules it falls under. If none applies, write a component or unit test.

## Test Cases

Always cover:
- Happy path first.
- Every branch and error path in the code under test.
- Edge cases and UI states **only where the code treats them differently**, e.g.:
  - loading data → pending, empty, error, success;
  - forms → each validation rule, a second submit while the first is in progress, rejection by the server;
  - permissions → an element hidden or disabled for a role;
  - values → empty, whitespace, just below / at / just above a boundary, empty collection.

**Input that the frontend can check is checked on the frontend**, before any request: required fields, formats, lengths, ranges. Test each such rule, even if the form does not check it yet. If the form leaves it to the server, the frontend validation is missing: add it when you are building or changing the form, otherwise report it to the user. The server still checks every rule, and it alone checks those that need its data, such as a taken email.

Validate a value the same way the server validates it (for example, trimmed only if the server trims it), and show the message at the field.

A feature's tests cover the logic that lives in the feature. Behavior that app-wide code gives to every feature, such as a global error handler or a session redirect, gets its own tests once, not once per feature.

### Never test
- Presentational components without logic.
- Generated code.
- Library behavior (React, the router, the data-fetching library, the form library).
- Thin pass-through code without logic.
- Styling and layout.

## Structure

### File Structure
- Unit and component tests sit next to the source: `UserForm.tsx` → `UserForm.test.tsx`, `parseDuration.ts` → `parseDuration.test.ts`.
- E2E tests sit in a top-level `e2e/` folder, one `*.spec.ts` file per flow, in one subfolder per feature area, named like the feature's folder in the source: `e2e/groups/create-group.spec.ts`. Tests of code wired once for the whole app (login, expired session, deep link, error handling) go in `e2e/app/`.
- Helpers that several test files share go in a shared folder, one file per subject: `src/test/expectations.ts` for unit and component tests, `e2e/utils/users.ts` for E2E tests. A helper that only one file uses stays in that file.

### Test naming

**`'<scenario>, <expected result>'`**, with `test`, not `it`.

- **Scenario**: starts with `when…` (state/condition) or `with…` (input). E.g. `when the server returns 409`, `with valid input`.
- **Expected result**: observable behavior, using verbs like `shows…`, `hides…`, `disables…`, `navigates to…`, `returns…`, `throws…`.
- **Never name implementation details**: no `calls the API`, `sets the state`, `renders UserList`.
- **Describe the result in words; never quote message text**: `shows the email-taken error`, not `shows "Email is already taken"`. Only the assertion holds the text.
- The file name names the subject. Don't wrap the whole file in a `describe`. Use `describe` only to group the tests of one user action when a component has several (`describe('delete', …)`), or of one function in a unit test file.

```ts
test('with valid input, shows the created group', …)
test('when the server returns 409, shows the email-taken error', …)
```

### Test conventions

- **Arrange / Act / Assert separated by blank lines**
- **Exactly one Act** per unit or component test. An E2E test is one flow of several steps.
- Multiple assertions are fine when they verify **one behavior**.
- **No unproven changes.** When the name claims that an action changes something, don't check only the state after the action. If that state was already there, the test passes without the change. Make Arrange guarantee a different starting state, or assert the starting state before the action. Seeing the test fail first does not always expose this: it can fail only because the button does not exist yet. For the starting state, assert something visible, not only that the new state is absent: an absence check also passes on a page that has not loaded yet.
- **No `if`, loops, `switch`, or `try/catch`** in tests.
- The same test with several inputs is a `test.each`.

```tsx
// Proves the starting state: without the first assertion, a page that is always Ukrainian passes.
test('when the language changes, shows the welcome message in the new language', async () => {
  const user = userEvent.setup();
  render(<HomePage />);
  await expectHeading('Good afternoon');

  await user.click(screen.getByRole('button', { name: 'Ukrainian' }));

  await expectHeading('Доброго дня');
});
```

## Helpers

A test body reads as a short description of the behavior. How the app renders an element, and the setup and steps that tests repeat, go behind named functions.

- **Extract on the second use** of the same setup, the same user steps, or an assertion that shows how the app renders something. When a second file needs the helper, move it to the shared folder and replace the copies in the same change.
- **A check that already reads well in one line stays inline**: `expect(saveButton).toBeDisabled()`, `await expect(page).toHaveURL('/login')`.
- **Name it after what the user sees or does**: `expectErrorToast`, `expectFieldError`, `expectLoginPage`, `saveNewPassword`. Never after the mechanism: `expectAlertRole`.
- **The values that the test is about are arguments**: the message, the label, the input. A helper never hides the Act, or the detail that makes this scenario different.
- **Expected text inside a helper is a literal**, never a production constant.
- **A helper matches how this app renders the element.** `expectErrorToast` can find `role="alert"` only in an app where nothing but a toast has that role. The names here are examples: each app gets the helpers that its own UI needs.

```ts
// ❌ Each test repeats how the app renders a toast and a field error.
expect(await screen.findByRole('alert')).toHaveTextContent('This organization is archived. You cannot add users to it.');
await waitFor(() => expect(screen.getByLabelText('Email')).toHaveAccessibleDescription('Enter a valid email address'));

// ✅ Each test says what the user sees.
await expectErrorToast('This organization is archived. You cannot add users to it.');
await expectFieldError('Email', 'Enter a valid email address');
```

## Test Data
- **Define a happy-path object** at the top of the test file, typed with the real type. A test changes only the property its name is about, with spread syntax. No builder functions.

```ts
const happyPathUser: User = { id: 123, name: 'Alice Archer', email: 'alice@example.com' };

const user = { ...happyPathUser, name: '' };
```

## Assertions
- The `test-data` skill says where an expected value comes from: a test input (`happyPathUser.email`) or a literal, never the app's code.
- **Use the most specific assertion.**
  - ✅ `expect(saveButton).toBeDisabled()`, `expect(rows).toHaveLength(3)`
  - ❌ `expect(saveButton.disabled === true && rows.length === 3).toBe(true)`
- No snapshot assertions.
