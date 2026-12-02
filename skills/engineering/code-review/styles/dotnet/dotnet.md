# .NET style preferences

## Expressions and layout

### Pattern matching over operators

Use `is null`, `is not null`, `is A or B`, relational patterns and `Count is 0`. The only exception is inside EF query expressions, where the compiler doesn't allow patterns.

```csharp
// write
if (user is null) ...
if (options.Port is < 1 or > 65535) ...
if (emails.Count is 0) ...
var isSecure = sslMode is SslMode.Require or SslMode.VerifyCA or SslMode.VerifyFull;

// not
if (user == null) ...
if (options.Port < 1 || options.Port > 65535) ...
```

### Null check after a fetch: an `if` guard, not `?? throw`

After a fetch, check for null with a separate `if` guard, not `?? throw`.

```csharp
// write
var user = await repo.GetById(userId);
if (user is null) throw new NotFoundException();

// not
var user = await repo.GetById(userId) ?? throw new NotFoundException();
```

`?? throw` is fine in initializers and expression-bodied properties, where an `if` cannot go:

```csharp
public int RequiredUserId => OptionalUserId ?? throw new UnreachableException("...");
```

### Validated parameter: reassign it, don't add a second local

When you validate or normalize a parameter, assign the result back to the parameter instead of declaring a new local for it.

```csharp
// write
public async Task<User> Login(string email, string password)
{
    email = email.Trim().ThrowIfInvalidEmail(nameof(email));
    var user = await userRepo.GetByEmail(email);
    ...
}

// not
public async Task<User> Login(string email, string password)
{
    var normalizedEmail = email.Trim().ThrowIfInvalidEmail(nameof(email));
    var user = await userRepo.GetByEmail(normalizedEmail);
    ...
}
```

Why: only one variable is left in scope, so later code can't use the raw value by mistake.

### Lambda bodies: braces for multi-line lambdas

Use braces for any lambda that spans more than one line. Exception: a predicate or a projection (`x => new Dto { ... }`) stays one expression even when it wraps. EF query lambdas have to be written that way anyway.

```csharp
// write
.Where(member => member.OrgId == orgId
    && member.Status == MemberStatus.Active)
.Select(animal => new GetAnimalListDto
{
    Id = animal.Id,
    Name = animal.Name,
})
.WithTracing(tracing =>
{
    tracing.AddSource(Telemetry.ActivitySource.Name)
        .AddOtlpExporter();
});

// not
.WithTracing(tracing => tracing
    .AddSource(Telemetry.ActivitySource.Name)
    .AddOtlpExporter());
```

### Materialize a LINQ chain with `.ToList()`, not a spread

End a LINQ chain with `.ToList()` or `.ToArray()` instead of wrapping it in a collection expression spread. Keep collection expressions for empty and literal collections (`[]`, `[a, b]`), for combining sources (`[.. defaults, .. extra]`) and for target types with no `To…()` method (`TheoryData<T>`).

```csharp
// write
var memberIds = group.Members.Select(x => x.Id).ToList();
public PagedData<TResult> Select<TResult>(Func<T, TResult> selector) => new(Data.Select(selector).ToList(), TotalPages);
public static TheoryData<OrgType> OrgTypes => [.. Enum.GetValues<OrgType>().Except(OrgType.None)];

// not
List<int> memberIds = [.. group.Members.Select(x => x.Id)];
public PagedData<TResult> Select<TResult>(Func<T, TResult> selector) => new([.. Data.Select(selector)], TotalPages);
```

Why: the chain reads left to right, source first and materialization last.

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

### Short names when the meaning stays clear

Shorten a name when a reader can expand it without stopping to think. Spell it out when they can't.

Examples of common names:
| Short name | Stands for |
|---|---|
| `svc`, `repo` (when multiple in scope - add prefix: `userRepo`, `fileSvc`) | services, repositories |
| `uow` | `IUnitOfWork` |
| `ctx` | `DbContext` / `HttpContext` (if both are in scope - use dbCtx/httpCtx)|
| `cfg` | configuration |
| `dto`, `req`, `res` | input DTO, request, result/response |
| `ct` | `CancellationToken` |
| `sut` | system under test (tests only) |

Examples that are not common, but meaning is still clear: pwdResReq, pwdHasher, tran (`IDbContextTransaction`).

### Naming of parameters in lambda
Use `x` as parameter name for a single-parameter one-line lambda.

`x` comes with two rules:
- Never shadow an outer `x`.
- Name the parameter of a multi-line lambda.

## Constructors

### Primary constructors; tuple assignment when you can't use one

Use a primary constructor for a class or struct whose constructor only takes its dependencies. Use the parameters directly; don't copy them into fields.

When a primary constructor doesn't fit (the constructor is `private`, the type has several constructors, or EF needs a parameterless one), a constructor that only copies parameters into members does it in one tuple assignment, expression-bodied if nothing else happens. Use tuple assignment only for plain parameter-to-member copies. Assign a computed or validated value in its own statement.

```csharp
// write
public class UnitOfWork(AppDbContext ctx) : IUnitOfWork { ... }

private DbContextTransactionWithTelemetry(IDbContextTransaction tran, Activity? activity) =>
    (_tran, _activity) = (tran, activity);

public OutboxEmail(string email, string subject, string body, IClock clock)
{
    (Email, Subject, Body) = (email, subject, body);
    CreatedOn = clock.GetCurrentInstant();
}

// not
public class UnitOfWork : IUnitOfWork
{
    private readonly AppDbContext _ctx;
    public UnitOfWork(AppDbContext ctx) { _ctx = ctx; }
}

private DbContextTransactionWithTelemetry(IDbContextTransaction tran, Activity? activity)
{
    _tran = tran;
    _activity = activity;
}

(Name, CreatedOn) = (dto.Name.ThrowIfNull(nameof(dto.Name)), clock.GetCurrentInstant());   // validated and computed values
```

Why: a tuple assignment marks a constructor as a plain copy at a glance. Any other statement in the constructor then stands out as real logic.

## Entities

### Rich entities, built from the input DTO

Entities validate their own data. Services don't validate on their behalf.

- Entity properties use `private set`. Change state through methods on the entity, which validate the new values.
- The entity's constructor takes the input DTO, validates it and sets the properties.
- If creating the entity needs I/O (e.g. a uniqueness check), use a static async factory method on the entity instead of a constructor. It takes the services it needs as parameters.
- Output DTOs are built in the output DTO's constructor, which takes the entity. If building it needs lookups, use a static async factory method on the DTO.
- Don't use mapping libraries (AutoMapper, Mapster) or `ToDto()` extension methods.

```csharp
// write
public class Animal : BaseEntity<int>
{
    public string Name { get; private set; }

    public Animal(CreateAnimalDto dto)
    {
        Name = dto.Name.ThrowIfEmpty(nameof(dto.Name)).ThrowIfStringTooLong(nameof(dto.Name));
    }
}

public class User : BaseEntity<int>
{
    public static async Task<User> Create(CreateUserDto dto, IUserRepo userRepo) { ... }
}

public class GetUserDto
{
    public GetUserDto(User user) { Id = user.Id; Email = user.Email; ... }
}

// not
public class Animal : BaseEntity<int>
{
    public string Name { get; set; }             // anyone can set it, unvalidated
}
var animal = new Animal { Name = dto.Name };     // validation is in a service, or missing
var res = mapper.Map<GetUserDto>(user);
var res = user.ToDto();
```

Why: an entity can't exist in an invalid state, and the code that builds a type sits in that type, where a reader looks for it.

### Input DTOs are fully nullable; entities validate them with `ThrowIf…` chains

Make every property of an input DTO nullable, required ones included. The entity validates and normalizes each value in one chain, where the guard returns the value. 
Use no DataAnnotations, no FluentValidation and no `[Required]`.

```csharp
// write
public sealed record CreateRoleDto(string? Name, Permission? Permissions, List<int?>? Numbers );

Name = dto.Name.ThrowIfNullOrWhiteSpace(nameof(dto.Name)).Trim().ThrowIfNameTooLong(nameof(dto.Name));
Permissions = dto.Permissions.ThrowIfNull(nameof(dto.Permissions)).ThrowIfInvalidEnumValue(nameof(dto.Permissions));
Numbers = dto.Numbers.EmptyIfNull().RemoveNulls();


// not
public sealed record CreateRoleDto([Required, MaxLength(64)] string Name, ...);
public class CreateRoleValidator : AbstractValidator<CreateRoleDto> { ... }
```

Why:
- The nullable types honestly describe untrusted input.
- There is one validation path, and it can't be skipped.
- `nameof` gives each field its own error.


### EF-only constructor: `private`, last in the class, CS8618 pragma

Every real constructor initializes all members. EF still needs a parameterless one: make it `private`, put it at the bottom of the class, and wrap it in a pragma that disables only CS8618, using this exact comment.

```csharp
// write
#pragma warning disable CS8618 // EF Core materialization only: every other constructor initializes all members
    private User() { }
#pragma warning restore CS8618

// not
#nullable disable
    [Obsolete(Constants.DoNotUseMeMessage)] protected User() { }
#nullable enable

public string Email { get; private set; } = null!;   // to silence the warning instead
// ef ctor
private User() { }
```

### Shared behaviour: default interface methods plus an `As<Role>` property

When several entities share a capability (e.g. has a profile picture), put that behaviour in default interface methods on a capability interface. Each implementing entity exposes the interface through an `As<Role>` property, so call sites never need a cast.

```csharp
// write
public interface IHaveProfilePic
{
    Guid? ProfilePicId { get; set; }
    IHaveProfilePic AsProfilePicOwner { get; }

    Task ReplaceProfilePic(S3File file) { ... }
}

public class User : IHaveProfilePic
{
    public IHaveProfilePic AsProfilePicOwner => this;
}

user.AsProfilePicOwner.ReplaceProfilePic(file);

// not
((IHaveProfilePic)user).OnProfilePicUploadCompleted(file); // `AsProfilePicOwner` states intent; a cast reads as a workaround.
public static class ProfilePicExtensions { ... }  // an entity can't override it
```

## Observability

### Logging: the static Serilog `Log`

Log through the static `Log`, not an injected `ILogger<T>`.
Exception: when logging needs testing, as it is part of core functionality for that piece of code. E.g. error handling middleware that must log errors.

Use message templates with camelCase property names, never string interpolation.

```csharp
// write
Log.Information("Attempting login for {email}", dto.Email);

// not
logger.LogInformation($"Attempting login for {dto.Email}");
Log.Information("Attempting login for {Email}", dto.Email);
```

## Misc

### Named arguments for unclear arguments

Name every argument that is a `bool`, `null` or a bare literal, and every argument in a long list of same-typed parameters. A long list goes one argument per line.

```csharp
// write
new LoginDto(email, password, rememberMe: true);
builder.AddJsonFile(path, optional: true, reloadOnChange: false);
new OutboxEmail(
    id: reader.GetInt64(0),
    email: reader.GetString(1),
    subject: reader.GetString(2));

// not
new LoginDto(email, password, true);
builder.AddJsonFile(path, true, false);
```

### `CancellationToken` usage

Domain services, repositories and endpoint handlers don't take a `CancellationToken`.
Most of them retun in milliseconds, so wins are minimal. While they pollute the whole call chain.
Exception: long running processes/requests that take long time to complete and are safe to interrupt mid-execution.

Hosted services, background workers and infra loops pass their `stoppingToken` down.

```csharp
// write
Task<User?> GetById(int id);
await ProcessPendingUploads(stoppingToken);   // inside a BackgroundService

// not
Task<User?> GetById(int id, CancellationToken ct = default);
```

### Line breaks: start the continuation with the operator

When a condition or method chain wraps, start each continuation line with its operator (`&&`, `||`, `??`, `.Call()`). An expression body's `=>` stays at the end of the signature line.
