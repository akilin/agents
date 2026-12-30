# C# approach rules

## Exceptions

### Throw `UnreachableException` for states only a bug can cause

When code reaches a state that only a bug in our own code could cause, throw `UnreachableException`:

- A broken invariant, e.g. a child whose `ParentId` doesn't match the parent holding it.
- A null where there can't be one.
- A method called in the wrong state.
- Self-contradicting data, e.g. the db reports a unique violation but no row matches.
- A `switch` arm that can't be hit.

The message names the impossible state and the values involved.

Not for bad input or expected failures: those get validation errors or domain exceptions.

```csharp
// write
if (file.Status is not FileStatus.Deleted)
{
    throw new UnreachableException("Unable to process termination of non-deleted file");
}

// not: the type doesn't say this is a bug
_ => throw new NotSupportedException($"Unexpected value {x}")
if (_isInitialized) throw new InvalidOperationException("Already initialized");

// not: hides the assumption; a null fails later with no message
public int RequiredUserId => UserId!.Value;
```

Why:
- The type tells whoever reads the log or code that this is a bug to fix, not input to reject or a case to handle.
- Searching for `UnreachableException` finds every invariant the code relies on.
- The message says which invariant broke without a debugger.

## Fail fast

### Fail at startup, not on first use

Make every failure show up as early as the code can detect it. A failure that does not depend on the input must stop the program at startup. Examples: a missing file, a malformed resource, a bad config value.

Look for work that can fail and that runs late:

- a `Lazy<T>` or a static initializer
- a field that loads on the first call
- the constructor of an object that is built on demand
- a check inside a method, on a value that was known at startup

When startup has all that the work needs, move the work there. Load and validate eagerly, then pass the result to the type that needs it. Leave late only what startup can't know, such as a check on the input.

Never go the other way: no edit moves a failure from startup to first use.

```csharp
// write: a missing file stops startup
var weakPasswords = File.ReadAllLines("weak-passwords.txt");
var hasher = new PasswordHasher(weakPasswords);

// not: a missing file fails the first call that hashes a password
private readonly Lazy<string[]> _weakPasswords = new(() => File.ReadAllLines("weak-passwords.txt"));
```

In ASP.NET, "at startup" means before the first request. See "Fail fast: before the first request, not on it" in [aspnet.md](aspnet.md).

Why: a failure at startup stops a broken deploy. A failure on first use reaches a user.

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
        Name = dto.Name.ThrowIfNullOrWhiteSpace(nameof(dto.Name));
    }

#pragma warning disable CS8618 // EF Core materialization only: every other constructor initializes all members
    private Product() { }
#pragma warning restore CS8618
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

Make every input DTO property nullable, required ones included. The entity validates and normalizes each value in one chain.

```csharp
// write
public record CreateRoleDto(string? Name, Permission? Permission, List<int?>? Ids);

Name = dto.Name.ThrowIfNullOrWhiteSpace(nameof(dto.Name)).Trim().ThrowIfStringTooLong(nameof(dto.Name));
Permission = dto.Permission.ThrowIfNull(nameof(dto.Permission)).ThrowIfInvalidEnumValue(nameof(dto.Permission));
Ids = dto.Ids.EmptyIfNull().RemoveNulls();

// not
public class CreateRoleValidator : AbstractValidator<CreateRoleDto> { ... }
```

Why:
- Nullable types honestly describe untrusted input.
- There is one validation path, and it can't be skipped.
- `nameof` gives each field its own error.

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

### Logging: static `Log` and message templates

Log through the static `Log`, not an injected `ILogger<T>`. Exception: when the logging itself must be tested because it's core to that code, e.g. error-handling middleware. There, disable RS0030 around the call, with a comment that says why the logging is tested.

Use message templates with camelCase property names, never string interpolation.

```csharp
// write
Log.Information("Login for {email}", email);

// not
logger.LogInformation($"Login for {email}");
Log.Information("Login for {Email}", email);
```

## Cancellation

### `CancellationToken` usage

Domain services, repositories and endpoint handlers don't take a `CancellationToken`: most return in milliseconds, so the win is small and the token pollutes the whole call chain. Exception: long-running operations that are safe to interrupt mid-execution.

Hosted services, background workers and infra loops pass their stopping token down.

```csharp
// write
Task<User?> GetById(int id);
await ProcessQueue(ct);   // inside a BackgroundService

// not
Task<User?> GetById(int id, CancellationToken ct = default);
```
