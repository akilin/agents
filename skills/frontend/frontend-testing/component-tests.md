# Unit and component tests

## Core Rules

Testing style: classicist (Detroit) by default.

- **The subject of a component test is a feature-level component**: a page, form, dialog or widget with behavior. Render it with its real children, real hooks, real providers and the real router on an in-memory history. Never mock a child component, never render shallowly.
- **Assert what the user observes**: text and elements on the screen, their state (disabled, checked, focused), and the page shown after a navigation. Never assert on component state, hook return values or calls between your own modules.
- A reusable component with its own logic (combobox, date picker) gets its own tests. A presentational component without logic gets none.

## Fakes

A component test may fake only these boundaries:
- **The network**, with MSW at the HTTP level. The app's fetch code, API module, data-fetching library and error mapping stay real.
- **Time and randomness** (`vi.useFakeTimers`, `vi.setSystemTime`).
- **Browser features jsdom lacks**, e.g. `IntersectionObserver`, the clipboard.
- **A third-party SDK**, through your own small adapter module. `vi.mock` is allowed for that adapter only. Don't mock what you don't own.

Never `vi.mock` your own components, hooks, stores, router or API module.

## Setting up the happy path

- **A request without a handler fails the test.** The shared MSW server listens with `onUnhandledFrame: 'error'` and resets its handlers after each test. Otherwise a missing or mistyped handler lets a test pass for the wrong reason.
- **Happy-path handlers are set in the file's `beforeEach`**, with the file's happy-path objects as responses. A test overrides only the handler its name is about, with `server.use(…)`.
- **One helper per file renders the subject and performs the action**, taking the input as an argument. The Arrange section of a test then reads as "what's different about this scenario".
- **The first test in each file is the happy path** using the defaults unchanged. It proves the defaults are valid, so every other test's override is the only thing that differs.
- For the pending state, the handler awaits `delay('infinite')`.

## What a feature's tests cover

- All logic that lives in the component: its branches, its validation, and the error handling the component registers for its own requests.
- Not the app-wide handling that every request falls back to (a global error toast, a redirect to login). That code gets one test file of its own, next to where it is wired.

## Reads and writes

- **Never assert that a read happened**, or how many times. Stub the response and assert what the screen shows.
- **For a write, assert what the user sees afterwards**: the success message, the navigation, the updated list. Persistence is covered by E2E tests.
- **Assert the request body only when the mapping from form to payload has logic** (trimmed values, date formats, conditional fields), in a dedicated test named after it. Capture the body in the handler.

## Logic and hooks

- Test logic through the component by default.
- When logic has many input combinations, extract it into a plain TypeScript function or class and unit test it with `test.each` and literal expected values. A unit test needs no fakes.
- Test a custom hook through a component that uses it. Use `renderHook` only for a reusable hook that several components share.

## Finding elements and acting

- Find elements the way a user does: `getByRole` with a name and `getByLabelText` first, then `getByText`. `getByTestId` is the last resort. Never `container.querySelector`.
- Act with `userEvent.setup()`. Never `fireEvent`.
- For async results, use `findBy…`. Never a fixed sleep.
- For "is not shown", use `queryBy…` with `not.toBeInTheDocument()`.

## Helpers

- `screen` is a global import. A helper does not take it as a parameter.
- **Wrap an assertion helper in `vi.defineHelper`.** A failure then points at the line of the test, not at a line inside the helper.

## Example

```ts
// src/test/expectations.ts: the assertions that several test files share
import { screen, waitFor } from '@testing-library/react';
import { expect, vi } from 'vitest';

export const expectSuccessToast = vi.defineHelper(async (message: string) => {
  expect(await screen.findByRole('status')).toHaveTextContent(message);
});

export const expectErrorToast = vi.defineHelper(async (message: string) => {
  expect(await screen.findByRole('alert')).toHaveTextContent(message);
});

export const expectFieldError = vi.defineHelper(async (label: string, message: string) => {
  await waitFor(() => expect(screen.getByLabelText(label)).toHaveAccessibleDescription(message));
});
```

```tsx
// src/users/CreateUserForm.test.tsx
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { http, HttpResponse } from 'msw';
import { beforeEach, expect, test } from 'vitest';
import { errorCodes } from '../api/errorCodes'; // generated from the backend; use a literal code only if the app has no such constants
import { expectErrorToast, expectFieldError, expectSuccessToast } from '../test/expectations';
import { problem, server } from '../test/server'; // `problem` builds an error response as the backend sends it
import { CreateUserForm } from './CreateUserForm';
import type { CreateUserRequest, User } from './types';

const happyPathInput: CreateUserRequest = { email: 'alice@example.com', name: 'Alice Archer' };
const happyPathUser: User = { id: 'u-137', email: 'alice@example.com', name: 'Alice Archer' };

beforeEach(() => {
  server.use(http.post('/api/users', () => HttpResponse.json<User>(happyPathUser, { status: 201 })));
});

async function submitForm(input: CreateUserRequest) {
  const user = userEvent.setup();
  render(<CreateUserForm />);
  await user.type(screen.getByLabelText('Email'), input.email);
  await user.type(screen.getByLabelText('Name'), input.name);
  await user.click(screen.getByRole('button', { name: 'Create user' }));
}

test('with valid input, shows the created user', async () => {
  await submitForm(happyPathInput);

  await expectSuccessToast(`${happyPathUser.name} was created`);
});

test.each(['   ', 'alice.example.com'])(
  'with invalid email "%s", shows the invalid-email error',
  async (email) => {
    await submitForm({ ...happyPathInput, email });

    await expectFieldError('Email', 'Enter a valid email address');
  },
);

test('when the organization is archived, shows the archived error', async () => {
  server.use(http.post('/api/users', () => problem(409, errorCodes.organizations.archived)));

  await submitForm(happyPathInput);

  await expectErrorToast('This organization is archived. You cannot add users to it.');
});

test('with spaces around the name, sends the trimmed name', async () => {
  let body: unknown;
  server.use(
    http.post('/api/users', async ({ request }) => {
      body = await request.json();
      return HttpResponse.json<User>(happyPathUser, { status: 201 });
    }),
  );

  await submitForm({ ...happyPathInput, name: '  Alice Archer  ' });

  await expectSuccessToast(`${happyPathUser.name} was created`);
  expect(body).toEqual({ email: happyPathInput.email, name: 'Alice Archer' });
});
```
