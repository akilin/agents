# ASP.NET practices

## Configuration

### Options class plus validator, validated on start

Bind each section to a `sealed` options class with a `SectionName` const and `required init` properties. Validate it with an `IValidateOptions<T>` that checks every key and adds every error, not only the first. In the validator, alias the section name as `private const string S`. The short name keeps the key strings short, so each check fits on one line more often. Register it with `ValidateOnStart`. Inject `IOptions<T>`. No DataAnnotations on options.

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
        var builder = new ValidateOptionsResultBuilder();
        if (options.Host.IsNullOrWhiteSpace()) builder.AddError("is required", $"{S}:host");
        if (options.Port is < 1 or > 65535) builder.AddError("must be 1-65535", $"{S}:port");
        return builder.Build();
    }
}

svc.AddOptionsWithValidateOnStart<SmtpOptions>()
    .BindConfiguration(SmtpOptions.SectionName);

// not
var host = cfg["smtp:host"] ?? throw ...;
svc.AddSingleton(cfg.GetSection("smtp").Get<SmtpOptions>()!);
```

Each key gets its own `if`, so one error never hides another. When one key needs two checks and the second makes sense only after the first passes ("required", then "valid format"), join them with `else if`:

```csharp
// write: the format check runs only when a value is present
if (options.Email.IsNullOrWhiteSpace())
{
    builder.AddError("is required", $"{S}:email");
}
else if (!EmailValidator.Validate(options.Email))
{
    builder.AddError("must be a valid email address", $"{S}:email");
}
```

Connection strings are a section too. Bind `ConnectionStrings` to one options class that has a property for each connection string, and check them all in one validator. Don't add an options class for each connection string.

```csharp
// write
internal sealed class ConnectionStringsOptions
{
    public const string SectionName = "ConnectionStrings";
    public required string Redis { get; init; }
    public required string Postgres { get; init; }
}

// not: one class and one validator for each connection string
internal sealed class RedisOptions
{
    public required string ConnectionString { get; init; }
}

// not: the check runs on the first request, not on start
var redisConStr = cfg.GetConnectionString("redis");
if (redisConStr is null) throw new InvalidOperationException("Connection string 'redis' is not configured.");
```

Why:
- It fails at startup and it reports every bad key at once, not just the first.
- Integration tests can override values through the normal configuration pipeline.

## Startup

### Verify every dependency before serving traffic

Bad config must stop the app at startup with a non-zero exit, never show up first as a failed request. Options validators catch malformed values without I/O. For what they can't see (a wrong db name, a missing bucket, rejected credentials), a `StartupTasks : IHostedLifecycleService` exercises each dependency in `StartingAsync`, which runs after options validation and before Kestrel or any worker starts:

- Database: open a connection, then run migrations.
- Object store: throw if the bucket doesn't exist. Don't create it.
- SMTP: connect and authenticate.

Retry connectivity failures a bounded number of times. Fail at once on what retrying can't fix (bad credentials, missing bucket). Log each check so the log shows which one failed. The last step builds each service whose constructor or factory can fail (see the next practice). `Main` logs the exception as fatal and returns `1`.

```csharp
// write
internal sealed class StartupTasks(IServiceProvider svc) : IHostedLifecycleService
{
    public async Task StartingAsync(CancellationToken ct)   // throwing here fails host startup
    {
        await ConnectAndMigrateDatabase(svc, ct);
        await EnsureBucketExists(svc, ct);
        await EnsureSmtpLoginWorks(svc, ct);
        BuildServicesThatCanFail(svc);
    }
    // other lifecycle methods return Task.CompletedTask
}

// not: runs before options validation, so a bad value shows up as a connection error
var app = builder.Build();
await EnsureBucketExists(app.Services, CancellationToken.None);
```

Why:
- A deploy with bad config crash-loops where everyone can see it, and the old instance keeps serving.
- Tests and tooling that run without infra skip the checks by not registering the service.

### Fail fast: before the first request, not on it

A failure that does not depend on the request must stop the app at startup. Examples: a missing or bad config value, a dependency that can't be reached, a missing file, a malformed resource. It must never show up first as a failed request.

Code runs at startup only if startup calls it. The container builds a service when something first resolves it, whatever its lifetime. So work in a constructor, a factory, a `Lazy<T>` or a static initializer waits for the first request that needs it.

When work that can fail waits for a request but does not need one, move it to startup. Where it goes depends on what can fail:

- **A config value**: an options class with a validator, validated on start (see "Options class plus validator, validated on start"). This covers every read and every check of a config value: a `cfg["…"]` lookup in a constructor or a method, a null check on a value, a parse of a value into a `Uri`, a `TimeSpan` or an enum. The validator does the check, and the service reads the value from `IOptions<T>` without a check.
- **An external dependency**: a check in `StartupTasks` (see "Verify every dependency before serving traffic").
- **Any other work**, such as a file read or a lookup table built from a resource: keep the work in the constructor or factory of the service, and make `StartupTasks` build the service. One method there, `BuildServicesThatCanFail`, resolves each such service. It resolves a scoped service in a scope. It runs after the dependency checks, so a constructor can use the database.

Building the service must run the work. If the work sits in a `Lazy<T>` or a static initializer of the service, make it eager first.

Don't add such work to the registration code. That code runs before `Build()`, so it runs before options validation. A `WebApplicationFactory` test also applies its config overrides inside `Build()`, so the work never sees them. Work that is already in the registration code can stay when it reads no config value, or when no test needs to override the value it reads.

Never go the other way: no edit moves work that can fail from startup code into code that runs on a request. A shorter registration is not worth a later failure.

```csharp
// write: the constructor reads the file, and StartupTasks builds the hasher before any request or worker
svc.AddSingleton<PasswordHasher>();

private static void BuildServicesThatCanFail(IServiceProvider svc)   // in StartupTasks, called last in StartingAsync
{
    svc.GetRequiredService<PasswordHasher>();

    using var scope = svc.CreateScope();
    scope.ServiceProvider.GetRequiredService<ReportRenderer>();
}

// leave: it already fails at startup, and it reads no config value
var weakPasswords = File.ReadAllLines("weak-passwords.txt");
svc.AddSingleton(new PasswordHasher(weakPasswords));

// not: the constructor reads the file, and nothing builds the hasher until the first login
svc.AddSingleton<PasswordHasher>();

// not: a bad `payments:baseUrl` fails the first payment, not the startup
internal sealed class PaymentClient(IConfiguration cfg)
{
    private readonly Uri _baseUrl = new(cfg["payments:baseUrl"] ?? throw new InvalidOperationException("payments:baseUrl is not configured."));
}
```

Why:
- A bad config value, a missing file and a malformed resource are all a broken deploy. Each must stop the deploy, not fail for the first user.
- `StartingAsync` runs after options validation and before Kestrel or any worker starts, so one method covers every lifetime with no rule about registration order.
- The method is one list of all that the app builds at startup.
- Unit tests pass both ways, so they don't show where a late failure hides.
