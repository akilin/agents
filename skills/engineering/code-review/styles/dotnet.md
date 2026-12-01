# .NET style preferences

## Naming

### No `Async` suffix on your own methods

Keep the suffix only on a method that wraps an `…Async` call (`IUnitOfWork.SaveChangesAsync` wraps `DbContext.SaveChangesAsync`) and on overrides of framework members (`ExecuteAsync`, `DisposeAsync`).
Or when class provides sync and async methods of same name.

```csharp
// write
Task<User> Login(SubmitLoginDto dto);

// not
Task<User> LoginAsync(SubmitLoginDto dto);
```

Why: nearly everything is async, so the suffix is noise.

### Acronyms: Pascal-case from three letters, upper-case for two

Treat acronyms of three or more letters as words. Keep two-letter acronyms upper-case.

```csharp
// write
GetAnimalDto, LinkTtl, GeneratePreSignedGetUrl, MicrosoftOidcTokenValidator, AwsObjectStore
IO, UI, Id

// not
GetAnimalDTO, LinkTTL, GeneratePreSignedGetURL, MicrosoftOIDCTokenValidator, AWSObjectStore
```

Why: word boundaries stay visible in compound names, and it matches the .NET convention.

### Short names only from a fixed list

Short names are fine for the roles that show up in nearly every file.

Examples:
| Short name | Stands for |
|---|---|
| `svc`, `repo` (also as suffixes: `userRepo`, `fileSvc`) | services, repositories |
| `uow` | `IUnitOfWork` |
| `ctx` | `DbContext` / `HttpContext` (if both are in scope - use dbCtx/httpCtx)|
| `cfg` | configuration |
| `dto`, `req`, `res` | input DTO, request, result/response |
| `ct` | `CancellationToken` |
| `sut` | system under test (tests only) |

Why: the listed names appear so often that they read as words. One-off abbreviations make the reader decode them.

### Naming of parameters in lambda
Use `x` as parameter name for a single-parameter one-line lambda.

`x` comes with two rules:
- Never shadow an outer `x`.
- Name the parameter of a multi-line lambda.
