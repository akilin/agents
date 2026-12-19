# E2E tests

E2E tests run in Playwright against the real frontend, the real API and a real database. Assume the app is already running; use the repo's existing way to point Playwright at it.

## Core Rules

- Do not add an E2E test for behavior that a component test can verify. SKILL.md lists what gets an E2E test.
- Never fake the network: no `page.route`, no MSW. A fake removes the only thing this level proves.
- One test is one user flow, in the order a user performs it.
- Arrange / Act / Assert stay separated by blank lines. Opening the page where the flow starts belongs to Arrange. Act is the steps of the flow under test. The steps that read the result back (open the list, search) belong to Assert.

## Writes

- For a write, assert the persisted state by reading it back, not only the success message. Read it back through the UI: reload, or open the page that shows it.
- If no page shows it, read it back with an API request through Playwright's `request` fixture.
- Never query the database.

## Test data

- Seeded data is read-only. A test may read it, and never changes or deletes it.
- A test creates the data it changes, with a unique name, so tests run in parallel and never depend on each other.
- A test finds its own data by that unique name, through the page's search or filter. Never rely on a position in a list or on the first page: the list also holds seeded data and other tests' data, and it can be paginated.
- Use the seeded user. Create a new user only when the test is about behavior between users, or about user-scoped state that other tests could disturb, such as a rate limit.

## Login

- Log in once, in a Playwright setup project, and reuse the stored session (`storageState`) in every test.
- One dedicated test covers the login flow itself.
- A test about an expired session removes the session from its own browser context (cookies or stored token). It never logs out, because a logout on the server can end the session the other tests share.

## Flakiness

- `retries` stays `0`, also in CI, with a comment in `playwright.config.ts` that says why. A flaky test is a bug in the test or the app: find the cause.

```ts
export default defineConfig({
  // No retries: a retry hides flakiness, and a flaky test is a bug in the test or the app.
  retries: 0,
});
```

- Never `waitForTimeout`. Use assertions that wait: `await expect(locator).toBeVisible()`.

## Finding elements

- `getByRole` with a name and `getByLabel` first, then `getByText`. `getByTestId` is the last resort. No CSS or XPath selectors.

## Helpers

- No page objects by default. A helper is a plain function with `page` as its first parameter, because one test can use several pages.
- No fixture that only passes `page` to the helpers. A fixture is for setup and cleanup that many specs repeat.

```ts
// e2e/utils/groups.ts: the steps that several group specs share
import type { Page } from '@playwright/test';

export async function searchGroups(page: Page, name: string) {
  await page.goto('/groups');
  await page.getByRole('searchbox', { name: 'Search groups' }).fill(name);
}
```

## Example

```ts
// e2e/groups/create-group.spec.ts
import { expect, test } from '@playwright/test';
import { searchGroups } from '../utils/groups';
import { expectSuccessToast } from '../utils/toasts';

test('with a new group, shows it in the group list', async ({ page }) => {
  const name = `Reading Group ${crypto.randomUUID()}`;
  await page.goto('/groups/new');

  await page.getByLabel('Name').fill(name);
  await page.getByRole('button', { name: 'Create group' }).click();

  await expectSuccessToast(page, `${name} was created`);
  await searchGroups(page, name);
  await expect(page.getByRole('link', { name })).toBeVisible();
});
```
