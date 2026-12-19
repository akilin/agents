---
description: Load the dotnet-testing skill before working on .NET tests
applyTo: '**'
---
### .NET tests
Before you write, change or review a C# test, load the `dotnet-testing` skill. Do this also when the `tdd` skill is already loaded. `tdd` covers the loop, and `dotnet-testing` covers the test itself.

Default to unit tests. Write an integration test only to check what a unit test can't: how the code works with a real database, another external system or the ASP.NET Core pipeline.
