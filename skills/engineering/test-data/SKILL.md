---
name: test-data
description: Rules for the values used in tests. Distinctive non-default values, and the names and emails of people. Use when writing or reviewing tests in any language, or when another skill needs the test data rules.
---

# Test data

- **Make values distinctive and non-default**: `137`, not `0` or `1`; `"Reading Club"`, not `""` or `"test"`; a different id per role. A value equal to a type default (`0`, `false`, `null`, an empty string, an empty GUID) can make a test pass by coincidence, especially with loose test doubles.
- **People come from the Alice and Bob cast**, each with a last name that starts with the same letter. `Alice Archer` is the main user, then `Bob Baker`, `Carol Cooper` and `Dave Draper`. `Trent Turner` is an admin. `Mallory Mason` is the person who must not get in.
- **Emails are the first name at a reserved domain**: `alice@example.com`. Use only `example.com` so mail can never reach a real mailbox.
