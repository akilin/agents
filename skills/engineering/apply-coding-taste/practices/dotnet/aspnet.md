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

services.AddOptionsWithValidateOnStart<SmtpOptions>()
    .BindConfiguration(SmtpOptions.SectionName);

// not
var host = cfg["smtp:host"] ?? throw ...;
services.AddSingleton(cfg.GetSection("smtp").Get<SmtpOptions>()!);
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

Retry connectivity failures a bounded number of times. Fail at once on what retrying can't fix (bad credentials, missing bucket). Log each check so the log shows which one failed. Resolve here any singleton whose factory connects; otherwise the first request does the connecting. `Main` logs the exception as fatal and returns `1`.

```csharp
// write
internal sealed class StartupTasks(IServiceProvider svc) : IHostedLifecycleService
{
    public async Task StartingAsync(CancellationToken ct)   // throwing here fails host startup
    {
        await ConnectAndMigrateDatabase(svc, ct);
        await EnsureBucketExists(svc, ct);
        await EnsureSmtpLoginWorks(svc, ct);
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
