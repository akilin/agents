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

// not
.WithTracing(tracing => tracing
    .AddSource(Telemetry.SourceName)
    .AddOtlpExporter());
```

### Materialize a LINQ chain with `.ToList()`, not a spread

End a LINQ chain with `.ToList()` or `.ToArray()`, not a collection-expression spread. Keep collection expressions for empty and literal collections (`[]`, `[a, b]`), combining sources (`[.. defaults, .. extra]`) and target types with no `To…()` method (`TheoryData<T>`).

```csharp
// write
var userIds = users.Select(x => x.Id).ToList();
public static TheoryData<Color> Colors => [.. Enum.GetValues<Color>()];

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
IO, UI, Id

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

## Entities

### Rich entities, built from the input DTO

Entities validate their own data. Services don't validate on their behalf.

- Properties use `private set`. State changes go through entity methods, which validate the new values.
- The constructor takes the input DTO, validates it and sets the properties.
- If creation needs I/O (e.g. a uniqueness check), use a static async factory method on the entity that takes the services it needs.
- An output DTO's constructor takes the entity. If building it needs lookups, use a static async factory method on the DTO.
- No mapping libraries (AutoMapper, Mapster) or `ToDto()` extension methods.

```csharp
// write
public class Product
{
    public string Name { get; private set; }

    public Product(CreateProductDto dto)
    {
        Name = dto.Name.ThrowIfEmpty(nameof(dto.Name));
    }
}

public static async Task<User> Create(CreateUserDto dto, IUserRepo repo) { ... }   // on User: needs I/O

public UserDto(User user) => (Id, Name) = (user.Id, user.Name);

// not
public string Name { get; set; }                 // anyone can set it, unvalidated
var product = new Product { Name = dto.Name };   // validation is in a service, or missing
var res = mapper.Map<UserDto>(user);
var res = user.ToDto();
```

Why: an entity can't exist in an invalid state, and the code that builds a type sits in that type, where a reader looks for it.

### Input DTOs are fully nullable; entities validate them with `ThrowIf…` chains

Make every input DTO property nullable, required ones included. The entity validates and normalizes each value in one chain, where each guard returns the value. No DataAnnotations, FluentValidation or `[Required]`.

```csharp
// write
public record CreateRoleDto(string? Name, Permission? Permission, List<int?>? Ids);

Name = dto.Name.ThrowIfNullOrWhiteSpace(nameof(dto.Name)).Trim().ThrowIfTooLong(nameof(dto.Name));
Permission = dto.Permission.ThrowIfNull(nameof(dto.Permission)).ThrowIfInvalidEnum(nameof(dto.Permission));
Ids = dto.Ids.EmptyIfNull().RemoveNulls();

// not
public record CreateRoleDto([Required, MaxLength(64)] string Name, ...);
public class CreateRoleValidator : AbstractValidator<CreateRoleDto> { ... }
```

Why:
- Nullable types honestly describe untrusted input.
- There is one validation path, and it can't be skipped.
- `nameof` gives each field its own error.

### EF-only constructor: `private`, last in the class, CS8618 pragma

Every real constructor initializes all members. EF still needs a parameterless one: make it `private`, put it at the bottom of the class, and wrap it in a pragma that disables only CS8618, with this exact comment.

```csharp
// write
#pragma warning disable CS8618 // EF Core materialization only: every other constructor initializes all members
    private User() { }
#pragma warning restore CS8618

// not
#nullable disable
    [Obsolete] protected User() { }
#nullable enable

public string Email { get; private set; } = null!;   // silences the warning instead
```

### Shared behaviour: default interface methods plus an `As<Role>` property

When several entities share a capability, put the behaviour in default interface methods on a capability interface. Each entity exposes the interface through an `As<Role>` property, so call sites never cast.

```csharp
// write
public interface IHaveAvatar
{
    Guid? AvatarId { get; set; }
    IHaveAvatar AsAvatarOwner { get; }

    void ReplaceAvatar(Image image) { ... }
}

public class User : IHaveAvatar
{
    public IHaveAvatar AsAvatarOwner => this;
}

user.AsAvatarOwner.ReplaceAvatar(image);

// not
((IHaveAvatar)user).ReplaceAvatar(image);      // a cast reads as a workaround
public static class AvatarExtensions { ... }  // an entity can't override it
```

## Observability

### Logging: the static Serilog `Log`

Log through the static `Log`, not an injected `ILogger<T>`. Exception: when the logging itself must be tested because it's core to that code, e.g. error-handling middleware.

Use message templates with camelCase property names, never string interpolation.

```csharp
// write
Log.Information("Login for {email}", email);

// not
logger.LogInformation($"Login for {email}");
Log.Information("Login for {Email}", email);
```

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

### `CancellationToken` usage

Domain services, repositories and endpoint handlers don't take a `CancellationToken`: most return in milliseconds, so the win is small and the token pollutes the whole call chain. Exception: long-running operations that are safe to interrupt mid-execution.

Hosted services, background workers and infra loops pass their `stoppingToken` down.

```csharp
// write
Task<User?> GetById(int id);
await ProcessQueue(stoppingToken);   // inside a BackgroundService

// not
Task<User?> GetById(int id, CancellationToken ct = default);
```

### Line breaks: start the continuation with the operator

When a condition or method chain wraps, start each continuation line with its operator (`&&`, `||`, `??`, `.Call()`). An expression body's `=>` stays at the end of the signature line.
