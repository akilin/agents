# ASP.NET practices

## Startup

### Verify every dependency before serving traffic

Bad config must stop the app at startup with a non-zero exit. It must never show up first as a failed request. Options validators catch malformed values without I/O. For problems they can't see (a wrong db name, a missing bucket, rejected credentials), a `StartupTasks : IHostedLifecycleService` exercises each dependency in `StartingAsync`. That runs after options validation and before Kestrel or any worker starts:

- Postgres: open a connection, then run migrations.
- Object store: throw if the app bucket doesn't exist. Don't create it.
- SMTP: connect and authenticate.

Retry connectivity failures a bounded number of times. Fail at once on what retrying can't fix, such as bad credentials or a missing bucket. Log each check so the log shows which one failed. Resolve here any singleton whose factory connects; otherwise the first request does the connecting. `Main` logs the exception as fatal and returns `1`.

```csharp
// write
internal sealed class StartupTasks(IServiceProvider svc) : IHostedLifecycleService
{
    //runs before Kestrel starts; throwing here fails host startup
    public async Task StartingAsync(CancellationToken cancellationToken)
    {
        await WaitForDbToComeOnline(svc);
        await SetupDatabase(svc);
        await VerifyObjectStoreIsUsable(svc);
        await VerifySmtpIsUsable(svc);
    }
    //other lifecycle methods return Task.CompletedTask
}

// not: runs before options validation, so a bad value shows up as a connection error
var app = builder.Build();
await VerifyObjectStoreIsUsable(app.Services);
```

Why:
- A deploy with bad config crash-loops where everyone can see it, and the old instance keeps serving.
- Integration tests and tooling that run without infra skip the checks by not registering the service.
