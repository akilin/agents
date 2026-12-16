---
applyTo: '**/*.cs'
---
### C#
- Prefer `NodaTime` types for dates and times. It's ok to use BCL types when a library takes them. Don't build a NodaTime value only to convert it at the call site.
- Don't use the null-forgiving operator (`!`) in production code: a null then crashes at runtime. Validate input with a guard. For a null that only a bug can cause, use `?? throw new UnreachableException("…")`. `!` is fine in tests, on `DbSet` properties (`= null!`) and in lambdas that EF Core translates to SQL (`.Include(x => x.Coupon!)`).
