## General style preferences

Readability is more important than brevity.

### Name by meaning, even when the name gets long

A name states exactly what something does or holds. Prefer a long, precise name over a short name plus a comment. Turn conditions and magic values into named locals or consts.

```csharp
// write
await CleanupFileUploadsThatNeverHappened(ct);
await CleanupFilesThatWereDeletedLongTimeAgo(ct);
await ProcessPendingUploads(ct);

var isFirstRealLogin = existingUser is null;
const int SpecialOwnerIdValueThatMeansAnimalsWithoutOwners = -1;
var resendTimeLimit = Duration.FromHours(1);

// not
await Cleanup(ct);   // removes stale uploads and old deleted files, then processes pending ones
if (existingUser is null && ...) ...
if (ownerId == -1) ...
```

Verbs carry fixed meanings:
- `Ensure…` throws when something isn't allowed.
- `ThrowIf…` is a guard that returns its value.
- `GetRequired…` throws when the thing is missing; `…OrDefault` or a `T?` return may give null.
- `Is` / `Has` / `Can` start booleans.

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
