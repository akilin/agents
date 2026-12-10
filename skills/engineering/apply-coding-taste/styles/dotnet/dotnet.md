# .NET style preferences

## Expressions and layout

### Pattern matching over operators

Use `is null`, `is not null`, `is A or B` and `Count is 0`. Use a relational pattern only to combine two or more comparisons on the same value (`is < 1 or > 65535`). A single comparison keeps its plain operator (`<=`, `>`). Exception: inside EF query expressions, where the compiler doesn't allow patterns.

```csharp
// write
if (user is null) ...
if (port is < 1 or > 65535) ...
if (items.Count is 0) ...
if (status is OrderStatus.Active or OrderStatus.Pending) ...
if (options.LifetimeMinutes <= 0) ...

// not
if (user == null) ...
if (port < 1 || port > 65535) ...
if (options.LifetimeMinutes is <= 0) ...   // one comparison: the pattern only adds `is`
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

### Lambda bodies: when to split and when to use braces

Split a lambda by how much it contains, not by line length. One simple expression stays on one line.

Use braces for:
- two or more statements, or control flow
- configuration through two or more chained calls, even if it fits on one line
- any other call chain that wraps, except in EF query lambdas, which can't have braces

Wrap without braces:
- a predicate with three or more conditions: one condition per line
- a projection that sets three or more members: one member per line

Short chains that compute a value or assert something stay on one line: `x => x.Name.Trim().ToLower()`, `x => x.Should().BeFalse()`.

```csharp
// write
users.Where(x => x.IsActive
    && x.Age >= MinimumAge
    && x.Country == country)
.Select(x => new GetUserDto
{
    Id = x.Id,
    Name = x.Name,
    Email = x.Email,
})
.WithTracing(x =>
{
    x.AddSource(Telemetry.SourceName)
        .AddOtlpExporter();
});
var normalizedNames = users.Select(x => x.Name.Trim().ToLower()).ToList();

// not
.WithTracing(x => x.AddSource(Telemetry.SourceName).AddOtlpExporter());
.WithTracing(x => x
    .AddSource(Telemetry.SourceName)
    .AddOtlpExporter());
```

### Method chains: one line, or one call per line

Count the method calls in the chain. Property access does not count.

Keep the chain on one line when it has:
- one or two calls
- any number of calls that validate and normalize one input value: `ThrowIf…` guards with steps such as `Trim()`

Put each call after the first on its own line when the chain:
- has three or more calls and is not a validation chain
- registers services on `IServiceCollection` (services, options, health checks, authentication) or configures an options builder (`DbContextOptionsBuilder`), from two calls

A chain that would go past the line length limit also splits this way, whatever its kind, validation chains and two-call chains included. The limit is `max_line_length` in the repo's `.editorconfig`. When that is `off` or not set, use 120.

The first call stays on the receiver's line. Start each later call on a new line, one level deeper.

```csharp
// write
var userIds = users.Select(x => x.Id).ToList();
Name = dto.Name.ThrowIfNullOrWhiteSpace(nameof(dto.Name)).Trim().ThrowIfTooLong(nameof(dto.Name));
var activeNames = users.Where(x => x.IsActive)
    .Select(x => x.Name)
    .ToList();
services.AddHealthChecks()
    .AddNpgSql(connectionString);
options.UseNpgsql(connectionString)
    .UseSnakeCaseNamingConvention();

// not
var activeNames = users.Where(x => x.IsActive).Select(x => x.Name).ToList();
var activeNames = users
    .Where(x => x.IsActive)
    .Select(x => x.Name)
    .ToList();
services.AddHealthChecks().AddNpgSql(connectionString);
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

Use `x` for the parameter of a single-parameter lambda:
- on one line
- in a predicate or projection that wraps
- in a configuration callback, with or without braces: a lambda that only calls methods or sets properties on its parameter (`AddOpenTelemetry`, `Configure<T>`, `AddDbContext`, `WithTracing`)

Use `ex` for an exception parameter, whatever the lambda's shape.

Name the parameter of any other lambda with braces, and each parameter of a lambda with two or more.

Never shadow an outer `x`. In a nested callback, name the inner parameter after what it configures.

```csharp
// write
services.AddAuthorization(x =>
{
    x.FallbackPolicy = x.DefaultPolicy;
    x.AddPolicy(Policies.Admin, policy => policy.RequireRole(Roles.Admin));
});
policy.Handle<HttpRequestException>(ex => ex.StatusCode is HttpStatusCode.ServiceUnavailable);

// not
services.AddAuthorization(options =>
{
    options.FallbackPolicy = options.DefaultPolicy;
    options.AddPolicy(Policies.Admin, x => x.RequireRole(Roles.Admin));
});
policy.Handle<HttpRequestException>(x => x.StatusCode is HttpStatusCode.ServiceUnavailable);
```

Why: in a configuration callback, the method names carry the meaning, and a repeated long name only adds noise. `ex` is the name every C# reader expects for an exception, as in `catch (Exception ex)`.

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

When a condition or method chain wraps, start each continuation line with its operator (`&&`, `||`, `??`, `.Call()`).

This includes the `=>` of an expression-bodied member: when the body doesn't fit on the signature line, start the body line with `=>`, one level deeper. A lambda's `=>` stays after its parameter (`x =>`), because the parameter is short and the arrow belongs to it.

```csharp
// write
public static Activity? StartActivity(string name, ActivityKind kind = ActivityKind.Internal)
    => ActivitySource.StartActivity(name, kind);
public static bool CanDownload(StoredFile file, IReadOnlyCollection<int> sharedFileIds)
    => file.IsPublic || sharedFileIds.Contains(file.Id);

// not
public static Activity? StartActivity(string name, ActivityKind kind = ActivityKind.Internal) =>
    ActivitySource.StartActivity(name, kind);
public static bool CanDownload(StoredFile file, IReadOnlyCollection<int> sharedFileIds) => file.IsPublic ||
    sharedFileIds.Contains(file.Id);   // the left edge shows only this line, which reads as the whole body
```

Why: the start of each line shows its role. A leading `=>` shows where the body begins, as a leading `&&` or `.` shows that the line continues. An operator at the end of a line is easy to miss, and then part of the condition goes unread (`file.IsPublic ||` above).
