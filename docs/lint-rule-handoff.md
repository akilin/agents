# Handoff: review of the oxlint and oxfmt rules

Read [lint-rule-changes.md](lint-rule-changes.md) first. It is the checklist of the review, with the decisions of the user so far. Checked items are finished. [lint-rule-review.md](lint-rule-review.md) has the background and the sandbox setup.

## Next steps

1. Ask the questions of the [open round](#open-round) again. The user saw them on 2027-01-02 and did not answer yet.
2. Apply the answers, run the test scripts that `AGENTS.md` names, and commit to `main`.
3. Ask about items 24 and 25 (formatter), and last 26 (`akilin/api-kit`, delayed until the user decides on it).
4. When all items are done, follow Section 14 of `lint-rule-review.md`. Then delete that file, `lint-rule-changes.md` and this file.

## How we work

- Ask in rounds of about 5 numbered questions, as text. Each question has a short code example that you ran, the cost, and your recommendation. Then wait for the answers.
- If the user answers with a question or a doubt, discuss it and ask again. Say so if you change your recommendation.
- Recommend a rule only if it is worth having in normal React and Mantine code. The user rejected the `unicorn` plugin and a rule about `.sort()`, because they were not.
- After each group, apply it, run the tests, update the checklist and the matching lines in `lint-rule-review.md`, and commit to `main`. Do not push, unless the user asks.
- Try config changes on a temporary clone of `akilin/demo-app`. It is a reference, not a source of truth. Install its packages with its own pnpm settings. Then add the latest `oxlint`, `oxlint-plugin-eslint` and `oxlint-tsgolint` to the clone. `demo-app` does not have `oxlint-tsgolint` yet, and without it the new config checks nothing.

## Open round

The rules and options are in `lint-rule-changes.md`. The results are from 2027-01-02, with oxlint 1.100.0 and oxfmt 0.85.0. Questions 1 to 4 add deferred rules. The rules of question 5 are on now, and upfront.

1. Item 19, `typescript/no-deprecated`. Recommendation: add.
   - Example: `z.string().email()` becomes `z.email()`. There is no automatic fix, and `tsc` does not report it.
   - Cost: a package update can add reports to code that nobody changed. `demo-app` has 2 reports, both in `src/test-setup.ts`.
2. Item 20, `no-console`. Recommendation: add.
   - Example: it reports `console.log('user', user)` and allows `console.warn`.
   - Cost: 0 reports in `demo-app`. It also applies to test files, so `passing_component_test` in `scripts/test-test-scripts.sh` must stop using `console.log`.
3. Item 22, icon buttons without a name. Recommendation: add.
   - Example: it reports `<CloseButton onClick={onDelete} />`. The accepted forms were tested, except `aria-labelledby`.
   - Cost: 0 reports in `demo-app`. From reading the selector, it also reports `<ActionIcon>{count}</ActionIcon>`, which has a name. That case was not run.
4. Item 23, `curly`. Recommendation: add, together with the new order in `format.sh`: oxfmt, `oxlint --fix`, oxfmt.
   - Example: a wrapped `if (…)` with `return 'archived';` on the next line gets braces. `--fix` adds them. A one-line `if`/`else` without braces is still accepted.
   - Cost: one more oxfmt run, 0.14 s on `demo-app`. With the current order, oxfmt wrapped a long `if` after the lint, and the next lint failed. This was reproduced.
5. Item 27, two default rules of the `vitest` plugin.
   - `vitest/valid-title`. Recommendation: off. It reports `describe(Page, …)`, `describe(Page.name, …)` and `test(name, …)` in a loop.
   - `vitest/require-to-throw-message`. Recommendation: keep. It reports `toThrow()` without a message, which also passes for a wrong error.

## Already done

Items 11, 15, 16 and 17 are applied in commit `9e294f2`. With them, `demo-app` gives 0 reports. `main` is not pushed.

React Compiler is decided, and it is on in `demo-app` (pushed to `main`). `demo-app` gets the new lint config later, through `/sync-configs`.
