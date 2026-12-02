# ASP.NET practices

## Startup

### Verify every dependency before serving traffic

Bad config must stop the app at startup with a non-zero exit, never show up first as a failed request. Options validators catch malformed values without I/O. For what they can't see (a wrong db name, a missing bucket, rejected credentials), a `StartupTasks : IHostedLifecycleService` exercises each dependency in `StartingAsync`, which runs after options validation and before Kestrel or any worker starts:

- Database: open a connection, then run migrations.
- Object store: throw if the bucket doesn't exist. Don't create it.
- SMTP: connect and authenticate.

Retry connectivity failures a bounded number of times. Fail at once on what retrying can't fix (bad credentials, missing bucket). Log each check so the log shows which one failed. Resolve here any singleton whose factory connects; otherwise the first request does the connecting. `Main` logs the exception as fatal and returns `1`.

```csharp
// write
internal sealed class StartupTasks(IServiceProvider serviceProvider) : IHostedLifecycleService
{
    public async Task StartingAsync(CancellationToken ct)   // throwing here fails host startup
    {
        await ConnectAndMigrateDatabase(serviceProvider, ct);
        await EnsureBucketExists(serviceProvider, ct);
        await EnsureSmtpLoginWorks(serviceProvider, ct);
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
