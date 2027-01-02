# Handoff: review of the oxlint and oxfmt rules

Read [lint-rule-changes.md](lint-rule-changes.md) first. It is the checklist of the review, with the decisions of the user so far. Checked items are finished. [lint-rule-review.md](lint-rule-review.md) has the background and the sandbox setup.

## Next steps

1. Ask about items 24 and 25 (formatter).
2. Apply the answers, run the test scripts that `AGENTS.md` names, and commit to `main`.
3. Ask about item 26 (`akilin/api-kit`), which is delayed until the user decides on it.
4. When all items are done, follow Section 14 of `lint-rule-review.md`. Then delete that file, `lint-rule-changes.md` and this file.

## How we work

- Ask in rounds of about 5 numbered questions, as text. Each question has a short code example that you ran, the cost, and your recommendation. Then wait for the answers.
- If the user answers with a question or a doubt, discuss it and ask again. Say so if you change your recommendation.
- Recommend a rule only if it is worth having in normal React and Mantine code. The user rejected the `unicorn` plugin and a rule about `.sort()`, because they were not.
- After each group, apply it, run the tests, update the checklist and the matching lines in `lint-rule-review.md`, and commit to `main`. Do not push, unless the user asks.
- Try config changes on a temporary clone of `akilin/demo-app`. It is a reference, not a source of truth. Install its packages with its own pnpm settings. Then add the latest `oxlint`, `oxlint-plugin-eslint` and `oxlint-tsgolint` to the clone. `demo-app` does not have `oxlint-tsgolint` yet, and without it the new config checks nothing.

## Already done

All lint rule items of this repo are applied: items 1 to 23 and 27, of which 18 and 21 are rejected. With them, `demo-app` gives 2 reports on 2027-01-02, both from `typescript/no-deprecated` in `src/test-setup.ts`. `main` is not pushed.

React Compiler is decided, and it is on in `demo-app` (pushed to `main`). `demo-app` gets the new lint config later, through `/sync-configs`.
