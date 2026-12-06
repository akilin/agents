# ASP.NET

Load the `dotnet-testing` skill if it's available.

Replay the saved request with `curl`. The stack trace in the API logs shows where to go next.

Levels:

1. **Integration test** through `WebApplicationFactory` or the project's test host.
2. **Unit test** for logic that needs neither the database nor HTTP.

You've gone too low if the bug depends on the real database, model binding, middleware, auth or DI. Never swap in an in-memory database.

For a 500, assert a success or a clear 4xx.

Run tests the way the repo says, e.g. `./test.sh` in `AGENTS.md`.
