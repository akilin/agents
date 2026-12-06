# ASP.NET backend

If the `dotnet-testing` skill is available, load it now with the Skill tool.

## Replaying the request

Save the failing request: method, path, query, body and the headers that matter (content type, culture, role), with tokens and cookies redacted. Replay it against the local API with `curl` to confirm it fails the same way. The API logs' stack trace tells you where to look next.

## Levels

1. **API integration test** through `WebApplicationFactory` or the project's test host, with its base classes, auth helpers and database setup, and the smallest data that triggers the bug.
2. **Unit test** when the failure comes from logic that needs neither the database nor the HTTP pipeline: domain logic, validation, mapping, calculations.

For a 500, the correct behaviour to assert is usually a success with the right body, or a 4xx with a clear error.

## Signs you've gone too low

The bug depends on the real database (SQL translation, constraints, transactions, collation, nulls), model binding or JSON, middleware or auth, DI wiring, or several requests in a row. Never swap in an in-memory database to get lower: it hides exactly these bugs.

## Data

Build it in the test, never from production. If you need its shape, ask for a redacted sample.

## Running tests

Follow the repo's instructions (`AGENTS.md` may say `./test.sh`, not `dotnet test`) and run only the one test.
