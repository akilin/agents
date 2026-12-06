# .NET style preferences

## Expressions and layout

### Pattern matching over operators

Use `is null`, `is not null`, `is A or B`, relational patterns and `Count is 0`. Exception: inside EF query expressions, where the compiler doesn't allow patterns.

```csharp
// write
if (user is null) ...
if (port is < 1 or > 65535) ...
if (items.Count is 0) ...
if (status is OrderStatus.Active or OrderStatus.Pending) ...

// not
if (user == null) ...
if (port < 1 || port > 65535) ...
```

### Null check after a fetch: an `if` guard, not `?? throw`

```csharp
// write
var user = await repo.GetById(id);
if (user is null) throw new NotFoundException();

// not
var user = await repo.GetById(id) ?? throw new NotFoundException();
```

`?? throw` is fine in initializers and expression-bodied members, where an `if` can't go:

```csharp
public int RequiredUserId => UserId ?? throw new UnreachableException("...");
```

### Validated parameter: reassign it, don't add a second local

When you validate or normalize a parameter, assign the result back to it instead of declaring a new local.

```csharp
// write (email is a parameter)
email = email.Trim().ThrowIfInvalidEmail(nameof(email));
var user = await repo.GetByEmail(email);

// not
var normalizedEmail = email.Trim().ThrowIfInvalidEmail(nameof(email));
var user = await repo.GetByEmail(normalizedEmail);
```

Why: only one variable is in scope, so later code can't use the raw value by mistake.

### Lambda bodies: braces for multi-line lambdas

Use braces for any lambda spanning more than one line. Exception: a predicate or a projection (`user => new Dto { ... }`) stays one expression even when it wraps; EF query lambdas have to anyway.

Split a lambda that configures something through two or more chained calls, even if it fits on one line. Predicates, projections and other lambdas that only compute a value can stay on one line.

```csharp
// write
users.Where(x => x.IsActive
    && x.Age >= MinimumAge
    && x.Country == country)
.Select(x => new GetUserDto
{
    Id = x.Id,
    Name = x.Name,
})
.WithTracing(tracing =>
{
    tracing.AddSource(Telemetry.SourceName)
        .AddOtlpExporter();
});
var normalizedNames = users.Select(x => x.Name.Trim().ToLower()).ToList();

// not
.WithTracing(x => x.AddSource(Telemetry.SourceName).AddOtlpExporter());
.WithTracing(tracing => tracing
    .AddSource(Telemetry.SourceName)
    .AddOtlpExporter());
```

### Materialize a LINQ chain with `.ToList()`, not a spread

End a LINQ chain with `.ToList()` or `.ToArray()`, not a collection-expression spread. Keep collection expressions for empty and literal collections (`[]`, `[a, b]`), combining sources (`[.. defaults, .. extra]`) and target types with no `To…()` method (`TheoryData<T>`). With no chain, only a copy or conversion of one source, either form is fine.

```csharp
// write
var userIds = users.Select(x => x.Id).ToList();
public static TheoryData<Color> Colors => [.. Enum.GetValues<Color>()];

// either is fine: no chain
List<User> snapshot = [.. users];
var snapshot = users.ToList();
int[] ids = [.. idSet];
Process([.. ids]);

// not
List<int> userIds = [.. users.Select(x => x.Id)];
```

Why: the chain reads left to right, source first and materialization last.

## Naming

### No `Async` suffix on your own methods

Keep the suffix only on a method that wraps an `…Async` call (`IUnitOfWork.SaveChangesAsync` wraps `DbContext.SaveChangesAsync`), on overrides of framework members (`ExecuteAsync`, `DisposeAsync`), and when a class has sync and async methods of the same name.

```csharp
// write
Task<User> Login(LoginDto dto);

// not
Task<User> LoginAsync(LoginDto dto);
```

Why: nearly everything is async, so the suffix is noise.

### Acronyms: Pascal-case from three letters, upper-case for two

```csharp
// write
UserDto, CacheTtl, GetUrl, OidcClient
IO, UI
Id   // an abbreviation, not an acronym

// not
UserDTO, CacheTTL, GetURL, OIDCClient
```

Why: word boundaries stay visible in compound names, and it matches the .NET convention.

### Short names when the meaning stays clear

Shorten a name when a reader can expand it without stopping to think. Spell it out when they can't.

| Short name | Stands for |
|---|---|
| `svc`, `repo` (prefix when several are in scope: `userRepo`, `fileSvc`) | services, repositories |
| `uow` | `IUnitOfWork` |
| `ctx` | `DbContext` / `HttpContext` (`dbCtx` / `httpCtx` when both are in scope) |
| `cfg` | configuration |
| `dto`, `req`, `res` | input DTO, request, result/response |
| `ct` | `CancellationToken` |
| `sut` | system under test (tests only) |

Less common but still clear: `pwdHasher`, `tran` (`IDbContextTransaction`).

### Lambda parameter names

Use `x` for the parameter of a single-parameter one-line lambda. Never shadow an outer `x`. Name the parameter of a multi-line lambda.

## Constructors

### Primary constructors; tuple assignment when you can't use one

Use a primary constructor for a type whose constructor only takes its dependencies. Use the parameters directly; don't copy them into fields.

When a primary constructor doesn't fit (it's `private`, there are several constructors, or EF needs a parameterless one), copy parameters into members in one tuple assignment, expression-bodied if nothing else happens. Tuple-assign only plain copies; a computed or validated value gets its own statement.

```csharp
// write
public class UserService(IUserRepo repo) { ... }

private Point(int x, int y) => (X, Y) = (x, y);

public Email(string to, string subject, IClock clock)
{
    (To, Subject) = (to, subject);
    CreatedAt = clock.Now();
}

// not
public class UserService
{
    private readonly IUserRepo _repo;
    public UserService(IUserRepo repo) { _repo = repo; }
}

private Point(int x, int y) { X = x; Y = y; }

(Name, CreatedAt) = (dto.Name.ThrowIfNull(nameof(dto.Name)), clock.Now());   // validated and computed values
```

Why: a tuple assignment marks a plain copy at a glance, so any other statement stands out as real logic.

## Misc

### Named arguments for unclear arguments

Name every argument that is a `bool`, `null` or a bare literal, and every argument in a long list of same-typed parameters. A long list goes one argument per line.

```csharp
// write
cfg.AddJsonFile(path, optional: true, reloadOnChange: false);
await emailSvc.Send(
    to: user.Email,
    subject: welcomeSubject,
    body: welcomeBody);

// not
cfg.AddJsonFile(path, true, false);
```

### Line breaks: start the continuation with the operator

When a condition or method chain wraps, start each continuation line with its operator (`&&`, `||`, `??`, `.Call()`). An expression body's `=>` stays at the end of the signature line.
