---
applyTo: '**/*.cs'
---
### C#
- Prefer `NodaTime` types for dates and times. It's ok to use BCL types when a library takes them. Don't build a NodaTime value only to convert it at the call site.
- Don't use the null-forgiving operator (`!`) in production code. Check for null with an `if` guard, and throw `UnreachableException` for a null that only a bug can cause. `!` is fine in tests, on `DbSet` properties as `= null!`, and in lambdas that EF Core translates to SQL.
- Entities validate their own data. Properties have `private set`, and the constructor takes the input DTO.
- Services, repositories and endpoint handlers don't take a `CancellationToken`, except in long-running work.
