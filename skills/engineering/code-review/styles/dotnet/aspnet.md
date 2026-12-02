# ASP.NET style preferences

## Configuration

### Options class plus validator, validated on start

Bind each section to a `sealed` options class with a `SectionName` const and `required init` properties. Validate it with an `IValidateOptions<T>` that does one check per line. Register it with `ValidateOnStart`. Inject `IOptions<T>`. No DataAnnotations on options.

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
    private const string Section = SmtpOptions.SectionName;

    public ValidateOptionsResult Validate(string? name, SmtpOptions options)
    {
        var builder = new ValidateOptionsResultBuilder();
        if (options.Host.IsNullOrWhiteSpace()) builder.AddError("is required", $"{Section}:host");
        if (options.Port is < 1 or > 65535) builder.AddError("must be 1-65535", $"{Section}:port");
        var res = builder.Build();
        return res;
    }
}

services.AddOptionsWithValidateOnStart<SmtpOptions>().BindConfiguration(SmtpOptions.SectionName);

// not
var host = cfg["smtp:host"] ?? throw ...;
services.AddSingleton(cfg.GetSection("smtp").Get<SmtpOptions>()!);
```

Why:
- It still fails at startup.
- It reports every missing key at once, not just the first.
- Integration tests can override values through the normal configuration pipeline.
