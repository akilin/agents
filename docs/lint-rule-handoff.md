# Handoff: review of the oxlint and oxfmt rules

Read [lint-rule-changes.md](lint-rule-changes.md) first. It is the checklist of the review, with the decisions of the user so far. Checked items are finished. [lint-rule-review.md](lint-rule-review.md) has the background and the sandbox setup.

## Next steps

1. Apply the items marked "Approved, not applied yet": 11, 15, 16 and 17. For item 17, also fix the sample tests in `scripts/test-test-scripts.sh` that have no `expect`. Run the test scripts that `AGENTS.md` names, and commit to `main`.
2. Ask the user about the open items: 19, 20, 22 and 23 (deferred rules), then 24 and 25 (formatter), and last 26 (`akilin/api-kit`, delayed until the user decides on it).
3. When all items are done, follow Section 14 of `lint-rule-review.md`. Then delete that file, `lint-rule-changes.md` and this file.

## How we work

- Ask in rounds of about 5 numbered questions, as text. Each question has a short code example that you ran, the cost, and your recommendation. Then wait for the answers.
- If the user answers with a question or a doubt, discuss it and ask again. Say so if you change your recommendation.
- Recommend a rule only if it is worth having in normal React and Mantine code. The user rejected the `unicorn` plugin and a rule about `.sort()`, because they were not.
- After each group, apply it, run the tests, update the checklist and the matching lines in `lint-rule-review.md`, and commit to `main`. Do not push, unless the user asks.
- Try config changes on a temporary clone of `akilin/demo-app`. It is a reference, not a source of truth. Install its packages with its own pnpm settings.

## Already done

React Compiler is decided, and it is on in `demo-app` (pushed to `main`). `demo-app` gets the new lint config later, through `/sync-configs`.
