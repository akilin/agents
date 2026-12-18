---
name: dotnet-testing
description: Writes and reviews .NET unit and integration tests. Test level selection, naming, file structure, test doubles, test data and assertions. Use when adding, changing, or reviewing tests in C# projects, or when the user asks for tests for a feature or bug fix.
---

# .NET testing

- Before writing or reviewing tests, load the `test-data` skill.
- Before writing or reviewing unit tests, read [unit-tests.md](unit-tests.md).

## Core Rules

- Never weaken, skip, or delete a test, or change its expected values, to make a failing test pass without the user's confirmation.
- Never disable parallelization or add retries to hide flakiness.
- Coverage is not a goal. Don't add tests just to raise it.

## Test Behavior, Not Implementation

A test is a claim about what users of the code can observe through its interface: return values, errors, state they can read back, and effects on outside systems. Private helpers, internal call order, and intermediate data are implementation.

## Test Type Selection

Test at the lowest level that can verify the behavior:
- **Unit tests**: pure domain logic, field validation, permission checks, and branches and error paths, including those in endpoint and authentication handlers. Stub the database reads that lead to each branch.
- **Integration tests**: API happy paths, handwritten SQL, errors that originate in the database, middleware and config wiring, behavior that could differ between a real database and in-memory objects/mocks, and our wrappers around external systems (e.g. test an object store wrapper against a real MinIO).

Do not add integration tests for behavior that can be covered by unit tests.

## Test Cases

Always cover:
- Happy path first.
- Every branch and error path, at the lowest level that can verify it.
- Edge cases **only where the code treats them differently** or the input's domain makes them likely, e.g.:
  - strings → `null`, empty, whitespace;
  - numeric limits → just below / at / just above the boundary;
  - collections → empty, single element, duplicates.

## Integration tests

- Each new API endpoint needs one happy-path API integration test, even if its logic is unit-tested. This verifies routing, serialization, DI and middleware wiring.
- For writes, assert the persisted state by reading it back, not only the status code or return value. Read back at the level under test: repository methods in a repository test, a `GET` endpoint in an API test. If that level has no read, go one level down. Unit tests never verify persistence, so this is the only place it is checked.
- If the only way to see a behavior is to look in the database, it needs an integration test. E.g. a repeated request does not add a second email to the outbox table.
- Do not test framework-guaranteed behavior, such as global authorization, unless the feature adds custom behavior.

### Repository tests
Add repository integration tests when the repository method contains any of:
- Handwritten SQL queries.
- Multiple database queries.
- Logic that depends on real database behavior, such as Postgres `citext`, unique constraints violations, referential integrity violations, transactions etc.

Decision question: **"Could this code behave differently against a real database than in memory or mocks?"** If yes, add repository-level integration tests.

## Structure

### File Structure
- Folder per class under test, file per method under test
- Put tests under `{Layer}/{SUT}Tests/` e.g. `Services/UserServiceTests/CreateUserTests.cs` or `Entities/UserTests/UserConstructorTests.cs` or `Controllers/UserControllerTests/DeleteUserTests.cs`.

### Test method naming

**`Method_Scenario_ExpectedResult`** — always exactly three parts.

- **Method**: production member name without `Async`.
- **Scenario**: starts with `When…` (state/condition), `With…` (input) or `ForAny…`. E.g. `WhenAlreadyShipped`, `WithActiveUser`, `ForAnyFormattedMoney`.
- **ExpectedResult**: observable behavior, using verbs like `Returns…`, `Throws…`, `Adds…`, `SetsStatusTo…`, `Raises…`, `Publishes…`, `Sends…`, `DoesNotSend…`.
- **Never name implementation details**: no `CallsRepository`, `InvokesMapper`, `UsesCache`.


### Test method conventions

- **Arrange / Act / Assert separated by blank lines**
- **Exactly one Act** per test.
- Multiple assertions are fine when they verify **one behavior**.
- **No `if`, loops, `switch`, or `try/catch`** in tests.

## Assertions
- The `test-data` skill says where an expected value comes from: a test input (`dto.Email`) or a literal, never production code.
- **An API test never takes the URL it calls in Act from production code.** Write the URL as a literal (`"/api/users"`). When many tests in a class call the same URL, declare it one time in the test class: `private const string Url = "/api/users";`. Clients depend on the URL, so a changed URL must fail a test.
- **Use the most specific assertion.**
  - ✅ `result.Should().Be(expected)`, `items.Should().ContainSingle()`
  - ❌ `(result.Status == OrderStatus.Cancelled && result.Lines.Count == 1).Should().BeTrue()`
- No `because:` text unless the reason isn't obvious from the test name.
