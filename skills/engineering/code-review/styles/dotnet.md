# .NET style preferences

## Control flow

### Prefer positive conditions over negated ones

Code is read far more often than it's written, and every negation adds a mental step for the reader. One `!` is cheap. In a condition that combines several terms, the reader has to invert each negated term and then work out what the whole expression means.

So when a condition can be written either way, prefer the form that states what is true. Prefer naming boolean members positively. For a long combination of checks, see *Name long conditions with locals* below.

```csharp
// prefer
if (str.HasValue) ...
if (user.IsActive) ...

// over
if (!string.IsNullOrWhiteSpace(str)) ...
if (!user.IsDisabled) ...
```

This is a preference, not a hard rule. Keep a negation when it's the most natural way to say something, such as a guard that throws when a check fails (`if (!user.CanEdit(doc)) throw ...;`). `is not null` and `is not X` read fine too, because the negation is a word placed right next to what it negates.

### Name long conditions with locals

When the reader would have to work out what a condition computes before they can see what it means, assign it to a local whose name states the meaning. The `if` then reads as a sentence, and the details are there for anyone who needs them.

```csharp
// prefer
var canSignIn = !user.IsDisabled && !user.IsLocked && !user.MustResetPassword;
if (canSignIn) ...

// over
if (!user.IsDisabled && !user.IsLocked && !user.MustResetPassword) ...
```

If the expression actually computes a few separate facts and then combines them, give each fact its own local and combine the locals in the condition.

```csharp
// prefer
var isImage = file.ContentType is "image/png" or "image/jpeg" or "image/webp";
var isLargerThanThumbnail = file.Width > ThumbnailSize || file.Height > ThumbnailSize;
var needsNewThumbnail = file.ThumbnailId is null || file.ThumbnailVersion < CurrentThumbnailVersion;
if (isImage && isLargerThanThumbnail && needsNewThumbnail) await GenerateThumbnail(file);

// over
if (file.ContentType is "image/png" or "image/jpeg" or "image/webp"
    && (file.Width > ThumbnailSize || file.Height > ThumbnailSize)
    && (file.ThumbnailId is null || file.ThumbnailVersion < CurrentThumbnailVersion))
    await GenerateThumbnail(file);
```

Why: the name tells the reader what the condition means, so they don't have to derive it from the expression. Each local is also a place to put a breakpoint and inspect the value.

If the condition is the method's whole result, use *One early return per case* below instead.

### Flat guard clauses

Check preconditions first and exit early, so the method reads as a vertical checklist followed by the main path.

**1. A guard with a single statement goes on one line, with no braces.**

```csharp
// write
if (dto is null) throw ...;
if (name.IsNullOrWhiteSpace()) return null;

// not
if (dto is null)
{
    throw ...;
}
```

**2. After a fetch, check for null with a separate `if` guard, not `?? throw`.**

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

### One early return per case, not one compound condition

When the result depends on several alternative conditions, give each its own `if (...) return ...;` and let the code that falls through handle what's left. Don't fold them into one `&&`/`||` expression, especially one built from negations.

```csharp
// write
bool ShouldSendReminder(Invoice invoice)
{
    if (invoice.IsPaid) return false;
    if (invoice.Customer.OptedOutOfReminders) return false;
    return invoice.IsOverdue(clock);
}

// not
bool ShouldSendReminder(Invoice invoice) =>
    !invoice.IsPaid && !invoice.Customer.OptedOutOfReminders && invoice.IsOverdue(clock);
```

Why:
- Each line states one case positively. The compound form describes the leftover case as "not this and not that", so the reader has to invert it to learn when the check passes.
- The reader can stop at the first line that matches. A single expression has to be parsed whole before it tells you anything.
- The order of checks is visible: cheap checks first, the expensive call last, only reached when needed. In the compound form that depends on short-circuiting, which is easy to break by reordering terms.
- Each case can be commented, debugged, diffed or deleted on its own.

A short condition with no negations, like `if (a && b)`, stays as it is. Apply this once there are three or more terms, negations, mixed `&&`/`||`, or an `await` inside the condition.

### Keep `else` when the two branches are peers

If two outcomes carry equal weight, write both branches as `if`/`else`, even when each one returns. Guards (a precondition followed by an early exit) never get an `else`.

```csharp
// write: two equal outcomes
if (IsPublicFile(file))
{
    return s3.GeneratePublicDownloadUrl(file);
}
else
{
    return await s3.GeneratePreSignedGetUrl(file);
}

// write: guard, then the main path
if (user is null) return null;
return new GetUserDto(user);

// not: a peer branch disguised as a guard
if (IsPublicFile(file))
{
    return s3.GeneratePublicDownloadUrl(file);
}
return await s3.GeneratePreSignedGetUrl(file);
```

Why: the shape tells the reader which case it is. An `if` alone means a precondition; `if`/`else` means two equal outcomes.

### Assign to `res`, then return it

Assign the value you return to a local, even when the `return` is on the next line.

```csharp
// write
var res = await GoogleJsonWebSignature.ValidateAsync(token, settings);
return res;

// not
return await GoogleJsonWebSignature.ValidateAsync(token, settings);
```

Why: there's a place to put a breakpoint and inspect the value, and every method has the same shape.

Exception: an expression-bodied member that only delegates (`=> repo.GetById(id);`).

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
| `svc`, `repo` (also as suffixes, when multiple in scope: `userRepo`, `fileSvc`) | services, repositories |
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

## Configuration

### Options class plus validator, validated on start

Bind each section to a `sealed` options class that has a `SectionName` const and `required init` properties. Validate it with an `IValidateOptions<T>` that does one check per line. Register it with `ValidateOnStart`. Inject `IOptions<T>`.

```csharp
// write
internal sealed class SmtpOptions
{
    public const string SectionName = "smtp";
    public required string Host { get; init; }
    public required int Port { get; init; }
}

internal sealed class SmtpOptionsValidator : IValidateOptions<SmtpOptions>
{
    private const string S = SmtpOptions.SectionName;

    public ValidateOptionsResult Validate(string? name, SmtpOptions options)
    {
        var result = new ValidateOptionsResultBuilder();
        if (options.Host.IsNullOrWhiteSpace()) result.AddError("is required", $"{S}:host");
        if (options.Port is < 1 or > 65535) result.AddError("must be 1-65535", $"{S}:port");
        return result.Build();
    }
}

services.AddOptionsWithValidateOnStart<SmtpOptions>().BindConfiguration(SmtpOptions.SectionName);

// not
cfg.CreateSectionReader("smtp").GetRequiredNonEmptyString("host");
services.AddSingleton(cfg.GetSection("smtp").Get<SmtpSettings>().ThrowIfNull(...));
```

Why:
- It still fails at startup.
- It reports every missing key at once, not just the first.
- Integration tests can override values through the normal configuration pipeline.

No DataAnnotations on options.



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

When a condition or method chain wraps, start each continuation line with its operator (`&&`, `||`, `??`, `.Call()`). An expression body's `=>` stays at the end of the signature line. There's no line-length limit, so break for readability, not at a column. Put EF query chains one call per line.
