---
name: test-data
description: "Rules for the values used in tests. Distinctive non-default values, the names and emails of people, and where an expected value comes from: a test input or a literal, never production code. Use when writing or reviewing tests in any language, or when another skill needs the test data rules."
---

# Test data

## Which values to use

- **Make values distinctive and non-default**: `137`, not `0` or `1`; `Reading Club`, not ` ` or `test`; a different id per role. A value equal to a type default (`0`, `false`, `null`, an empty string, an empty GUID) can make a test pass by coincidence, especially with loose test doubles.
- **People come from the Alice and Bob cast**, each with a last name that starts with the same letter. `Alice Archer` is the main user, then `Bob Baker`, `Carol Cooper` and `Dave Draper`. `Trent Turner` is an admin. `Mallory Mason` is the person who must not get in.
- **Emails use a short name at a reserved domain**: `alice@example.com`. Use only `example.com` so mail can never reach a real mailbox.

## Where a value comes from

- **An expected value comes from the test, never from production code.** Never read it from a constant, a message file or a route definition, and never recompute it with production logic. A test that reads the constant the code reads compares the code with itself, so it stays green when the constant changes by mistake. Types, enum members (`OrderStatus.Cancelled`), error-code constants (`HttpErrorCodes.NotFound`, `errorCodes.users.emailTaken`) and exception types are not values: use them as they are.
- **A value that the test put in is asserted through the input** (`dto.Name`, `happyPathUser.email`), also when the test generated it. After a create, read the record back and assert that its name equals `dto.Name`. Do not repeat the value as a second literal.
- **A value that the code derives is a literal.** This includes the text that a user sees and URLs: write `"Enter a valid email address"` in the test, never `ErrorMessages.InvalidEmail`. When the derived value contains an input, write the literal text around the input: `$"Email {dto.Email} is already taken."`, not `"Email alice@example.com is already taken."`. The same form then works when the input is generated.
- **A constant from production code may set up a test only when the test claims nothing about its value**: the route of the page that the test opens, the login and password of a seeded user, a configuration key. A value that the test claims something about, whether it is expected or is the scenario, comes from the test: a boundary value is `50` and `51`, not `Limits.MaxNameLength + 1`. A boundary value that is built from the constant moves with it, so the test passes for any limit.
- **A constant that the test file declares is not production code.** These rules forbid values from production code. They do not forbid names. When many tests in a file use one value, declare it one time in that file, with a literal as its value: 20 tests of one endpoint share `private const string Url = "/api/users";`. Do not repeat the literal in each test, and never give the constant a value from production code (`Url = ApiUrls.Users`). A value that one test uses one time stays inline.
