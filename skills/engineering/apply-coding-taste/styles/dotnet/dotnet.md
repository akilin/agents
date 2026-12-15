# .NET style preferences

## Expressions and layout

### Pattern matching over operators

Use `is null`, `is not null`, `is A or B` and `Count is 0`. Use a relational pattern only to combine two or more comparisons on the same value (`is < 1 or > 65535`). A single comparison keeps its plain operator (`<=`, `>`). Exception: inside EF query expressions, where the compiler doesn't allow patterns.

```csharp
// write
if (user is null) ...
if (port is < 1 or > 65535) ...
if (items.Count is 0) ...
if (status is OrderStatus.Active or OrderStatus.Pending) ...
if (options.LifetimeMinutes <= 0) ...

// not
if (user == null) ...
if (port < 1 || port > 65535) ...
if (options.LifetimeMinutes is <= 0) ...   // one comparison: the pattern only adds `is`
```

### Failure checks: an `if` guard, not a `throw` inside an expression

Write a check that throws as an `if` guard, not as `?? throw` or as a ternary with a `throw` branch.

```csharp
// write
var user = await repo.GetById(id);
if (user is null) throw new NotFoundException();

// not
var user = await repo.GetById(id) ?? throw new NotFoundException();
return user is null ? throw new NotFoundException() : user.Email;
```

This applies to every check on a value the code just got, not only a call to a repository: an `out` variable, a dictionary or cache lookup, a parsed value.

Exception: use a `throw` expression where there is no block for a guard. There are two such places:

- a field or property initializer, which is outside any method. A local variable declaration, `using var` included, is not covered: the method body has room for a guard.
- an expression-bodied member whose whole body is `value ?? throw …` or `condition ? value : throw …`. Such a member returns the value or throws, so keep its expression body.

```csharp
private readonly int _iterationCount = iterationCount > 0
    ? iterationCount
    : throw new UnreachableException("...");

public int RequiredUserId => UserId ?? throw new UnreachableException("...");

public static T ThrowIfInvalidEnum<T>(this T val, string field) where T : struct, Enum
    => Enum.IsDefined(val) ? val : throw new FieldErrorException(ParamErrorCodes.InvalidValue, field);
```

The exception does not cover a `throw` that is only one part of the body, such as an argument of a call (`=> Send(user.Email ?? throw …)`). In that case, change the member to a block body and write the check as an `if` guard.

### Expression-bodied members: readability decides, not length

Use an expression body when the whole body is one expression that is easy to read. A body of many lines is fine when it reads from top to bottom, one step per line: a query chain, a `switch` expression, an object initializer, a wrapped condition.

Use a block body when the expression is hard to read as one piece. The usual sign is nesting: the reader must keep one part in mind to understand another, such as a conditional inside a branch of another conditional. In the block body, each case gets its own statement.

```csharp
// write: four lines, but each line is one step
public Task<List<string>> GetActiveEmails(int orgId)
    => ctx.Users
        .Where(x => x.OrgId == orgId && x.IsActive)
        .Select(x => x.Email)
        .ToListAsync();

// write: each case is one statement
private Session GetRequiredSession(string key)
{
    if (!sessions.TryGetValue(key, out Session? session)) throw new NotFoundException();
    if (session is null) throw new UnreachableException($"Session for key '{key}' is null");
    return session;
}

// not: the reader must keep the ternary in mind to read the `?? throw` inside its branch
private Session GetRequiredSession(string key)
    => sessions.TryGetValue(key, out Session? session)
        ? session ?? throw new UnreachableException($"Session for key '{key}' is null")
        : throw new NotFoundException();
```

Why: an expression body is there to make a member easier to read, not only shorter. A long expression with one shape reads easily. A short one with nested branches does not.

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

### Awaited values: a named local, not `(await …).Member`

Never access a member on a parenthesized `await`. Put the awaited value in a named local and use it in the next statement. In a lambda, this means braces.

```csharp
// write
var userExists = await ctx.Users.AnyAsync(x => x.Email == email, ct);
userExists.Should().BeFalse();

// not
(await ctx.Users.AnyAsync(x => x.Email == email, ct)).Should().BeFalse();
```

Why: the reader sees the steps in the order they happen, and the local says what the value means.

### Lambda bodies: when to split and when to use braces

One simple expression stays on the line of its `=>`. Short chains that compute a value or assert something count: `x => x.Name.Trim().ToLower()`, `x => x.Should().BeFalse()`.

Use braces for everything else:
- two or more statements, or control flow
- configuration through two or more chained calls, even if it fits on one line
- any other body that takes more than one line

Only these wrap without braces:
- a predicate with three or more conditions: one condition per line
- a body that is one `new` expression with an initializer, such as a projection or a factory callback: `new Type` stays on the line of its `=>`, and the initializer goes one member per line. Wrap it when it sets three or more members, or when it would go past the line length limit on one line.
- a body that is one call or one `new` with split arguments: the call stays on the line of its `=>`, and it splits as *Argument lists: break where the sentence breaks* says. When that rule asks for a local, the lambda gets braces.
- the body of an EF query lambda, which can't have braces

Never give one simple expression braces and `return` only to make a line shorter. A predicate with three or more conditions, a `new` with an initializer and a call or a `new` with split arguments wrap as the list above says. For any other simple expression in a lambda that is the only argument of a call, use the length of the line with the whole call on one line:
- up to 15 characters over the line length limit: leave the call on one line
- more than 15 characters over, and the body is a condition: move the condition to a method with a name that says what it means, and pass the method. An expression tree, such as an EF query lambda, can't take a method, because the method does not translate to SQL. Its condition wraps without braces.

```csharp
// write
.Where(x => x.IsActive
    && x.Age >= MinimumAge
    && x.Country == country)

.Select(x => new GetUserDto
{
    Id = x.Id,
    Name = x.Name,
    Email = x.Email,
})

.Select(x => new UserDto(
    Id: x.Id,
    Name: x.Name,
    Email: x.Email,
    Role: x.Role))

.WithTracing(x =>
{
    x.AddSource(Telemetry.SourceName)
        .AddOtlpExporter();
});

var normalizedNames = users.Select(x => x.Name.Trim().ToLower()).ToList();

await ExecuteDbOperations(async ctx =>
{
    var userExists = await ctx.Users.AnyAsync(x => x.Email == email, ct);
    userExists.Should().BeFalse();
});

// write: 130 characters on one line, up to 15 over the limit, so the call stays on one line
var firstOpenInvoice = invoices.Find(x => x.Status is InvoiceStatus.Sent or InvoiceStatus.PartiallyPaid or InvoiceStatus.Overdue);

// write: with the condition in a lambda, the line had 150 characters, more than 15 over the limit. The condition got a method
var parcelsToReturn = parcels.FindAll(IsUndeliverable);

private static bool IsUndeliverable(Parcel parcel)
    => parcel.Status is ParcelStatus.AddressNotFound or ParcelStatus.RefusedByRecipient or ParcelStatus.HeldAtCustoms;

// not
.Select(x =>
{
    return new GetUserDto
    {
        Id = x.Id,
        Name = x.Name,
        Email = x.Email,
    };
})   // braces and `return` around one `new` expression

var firstOpenInvoice = invoices.Find(x =>
{
    return x.Status is InvoiceStatus.Sent or InvoiceStatus.PartiallyPaid or InvoiceStatus.Overdue;
});   // braces and `return` around one condition, only to make the line shorter

.WithTracing(x => x.AddSource(Telemetry.SourceName).AddOtlpExporter());
.WithTracing(x => x
    .AddSource(Telemetry.SourceName)
    .AddOtlpExporter());

await ExecuteDbOperations(async ctx =>
    (await ctx.Users.AnyAsync(x => x.Email == email, ct)).Should().BeFalse());
```

### Method chains: one line, or one step per line

Count the method calls in the chain. Property access and a leading `new` expression do not count.

Keep the chain on one line when it has:
- one or two calls
- any number of calls that validate and normalize one input value: `ThrowIf…` guards with steps such as `Trim()`

Split the chain when it:
- has three or more calls and is not a validation chain
- registers services on `IServiceCollection` (services, options, health checks, authentication), from two calls
- configures a builder, from two calls: an options builder (`DbContextOptionsBuilder`), a builder that a lambda takes (`x.AddSource(…).AddOtlpExporter()`) or an object the chain creates with `new` (`new LoggerConfiguration()`). A chain on an `EntityTypeBuilder<T>` is not one of these and follows the call count: `user.HasIndex(x => x.Email).IsUnique();` stays on one line.
- has two or more calls, and one of them takes more than one line: wrapped arguments, an initializer, or a lambda with braces

A chain that would go past the line length limit also splits, whatever its kind, validation chains and two-call chains included.

A split chain has one step per line. What goes on the first line depends on how the chain starts:
- A query: a LINQ or EF chain on a collection or a query source (`users`, `ctx.OutboxEmails`). The source is the first step, so it stands alone on the first line.
- A `new` expression. The new object is the first step, so it stands alone on the first line.
- Any other chain (`svc.…`, `options.…`, a lambda parameter, `act.Should()`): the first call stays on the receiver's line.

Start each later call on a new line, one level deeper. When the first line opens a lambda with braces, the later calls are not deeper: each dot aligns with the `})`. A property that leads to a call stays on that call's line: `.ReadFrom.Configuration(cfg)`.

```csharp
// write
var userIds = users.Select(x => x.Id).ToList();
Name = dto.Name.ThrowIfNullOrWhiteSpace(nameof(dto.Name)).Trim().ThrowIfTooLong(nameof(dto.Name));
var activeNames = users
    .Where(x => x.IsActive)
    .Select(x => x.Name)
    .ToList();
var lastEmail = await ctx.OutboxEmails
    .OrderByDescending(x => x.CreatedOn)
    .FirstOrDefaultAsync(x => x.Email == email);   // two calls, split only because one line is too long
Log.Logger = new LoggerConfiguration()
    .ReadFrom.Configuration(cfg)
    .Enrich.WithProperty("app", appName)
    .CreateLogger();
svc.AddHealthChecks()
    .AddNpgSql(connectionString);
options.UseNpgsql(connectionString)
    .UseSnakeCaseNamingConvention();
svc.AddHttpClient<PaymentClient>(x =>
{
    x.BaseAddress = paymentsUrl;
    x.Timeout = PaymentTimeout;
})
.AddStandardResilienceHandler();   // the first line opens a lambda with braces, so the dot aligns with the `})`
var userDtos = users
    .Select(x => new UserDto(
        Id: x.Id,
        Name: x.Name,
        Email: x.Email,
        Role: x.Role))
    .ToList();   // two calls, split because one of them takes more than one line
userRepoMock.Setup(x => x.GetUser(userId))
    .ReturnsAsync(new User(
        Id: userId,
        Name: "Alice",
        Email: "alice@example.com",
        Role: Roles.Admin));

// not
var activeNames = users.Where(x => x.IsActive).Select(x => x.Name).ToList();
var activeNames = users.Where(x => x.IsActive)   // the source and the first step share a line
    .Select(x => x.Name)
    .ToList();
var lastEmail = await ctx.OutboxEmails.OrderByDescending(x => x.CreatedOn)
    .FirstOrDefaultAsync(x => x.Email == email);
Log.Logger = new LoggerConfiguration().ReadFrom.Configuration(cfg)
    .Enrich.WithProperty("app", appName)
    .CreateLogger();
svc.AddHealthChecks().AddNpgSql(connectionString);
var userDtos = users.Select(x => new UserDto(
    Id: x.Id,
    Name: x.Name,
    Email: x.Email,
    Role: x.Role)).ToList();   // `.ToList()` is at the end of an argument line, where it is easy to miss
userRepoMock.Setup(x => x.GetUser(userId)).ReturnsAsync(new User(
    Id: userId,
    Name: "Alice",
    Email: "alice@example.com",
    Role: Roles.Admin));
```

Why: each line of a split chain is one step, so the left edge reads as a list: take the outbox emails, order them, pick the first match. A source or a `new` expression that shares its line with the first call hides that call.

### Materialize a LINQ chain with `.ToList()`, not a spread

End a LINQ chain with `.ToList()` or `.ToArray()`, not a collection-expression spread. Keep collection expressions for empty and literal collections (`[]`, `[a, b]`), combining sources (`[.. defaults, .. extra]`) and target types with no `To…()` method (`TheoryData<T>`). With no chain, only a copy or conversion of one source, either form is fine.

```csharp
// write
var userIds = users.Select(x => x.Id).ToList();
public static TheoryData<Color> Colors => [.. Enum.GetValues<Color>()];

// either is fine: no chain
List<User> snapshot = [.. users];
var snapshot = users.ToList();
int[] ids = [.. idSet];
Process([.. ids]);

// not
List<int> userIds = [.. users.Select(x => x.Id)];
```

Why: the chain reads left to right, source first and materialization last.

### Collection expressions: one line, or one element per line

When a collection expression is the whole value of a field or property, keep it on one line when both are true:
- every element is a literal or a plain name
- the line has at most 100 characters

Otherwise, put one element per line. The `[` stays on the line of the `=>` or `=`, and the `]` goes on its own line. An empty or one-element collection stays on one line.

Everywhere else (a local, an argument, a return value), keep the collection expression on one line when it fits within the line length limit. When it does not fit, put one element per line there too.

```csharp
// write
public static readonly int[] RetryDelaysMs = [100, 500, 2000];
private static readonly string[] AllowedExtensions = [".jpg", ".png"];
private static IEnumerable<Type> AuditConsumers => [
    typeof(UserCreatedConsumer),
    typeof(UserDeletedConsumer)
];   // each element is an expression
public static IEnumerable<string> RequiredScopes => [
    OrdersRead,
    OrdersWrite,
    InvoicesRead,
    InvoicesWrite,
    CustomersRead
];   // more than 100 characters on one line
private static readonly List<string> NoRoles = [];
var statuses = await GetStatuses([userId, managerId]);

// not
private static readonly string[] AllowedExtensions = [
    ".jpg",
    ".png"
];   // short literals on a short line
private static IEnumerable<Type> AuditConsumers => [typeof(UserCreatedConsumer), typeof(UserDeletedConsumer)];
private static IEnumerable<Type> AuditConsumers
    => [typeof(UserCreatedConsumer), typeof(UserDeletedConsumer)];
public static IEnumerable<string> RequiredScopes => [OrdersRead, OrdersWrite, InvoicesRead, InvoicesWrite, CustomersRead];
```

Why: a collection in a field or property is a list that the class keeps and that grows over time. With one element per line, the reader sees each entry on the left edge, and a new entry is a one-line diff. A few short literals or names read at a glance, so they do not need a line each.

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
IO, UI
Id   // an abbreviation, not an acronym

// not
UserDTO, CacheTTL, GetURL, OIDCClient
```

Why: word boundaries stay visible in compound names, and it matches the .NET convention.

### Fixed names for common types

Always use these names for values of these types. The rule applies to local variables, method parameters and lambda parameters. Apply it before every other naming rule, including the `x` rule for lambdas.

| Type | Name |
|---|---|
| `IServiceProvider`/`IServiceCollection` | `svc` |
| any `Exception` | `ex` |
| `CancellationToken` | `ct` |
| `DbContext` / `HttpContext` | `ctx` (`dbCtx` / `httpCtx` when both are in scope) |

When two values of the same type are in scope, add a short prefix to the second one: `ex` and `pgEx`, `svc` and `scopeSvc`. An override also uses these names, even when the base method names the parameter differently.

An `IServiceCollection` and an `IServiceProvider` cannot both be `svc`. When both are in scope, the collection keeps `svc` and the provider is `sp`. A lambda parameter counts: `svc.AddDbContext<AppDbContext>((sp, o) => …)`.

```csharp
// write
internal sealed class StartupTasks(IServiceProvider svc) : IHostedLifecycleService
public static IServiceCollection AddEmail(this IServiceCollection svc, IConfiguration cfg)
protected override Task ExecuteAsync(CancellationToken ct)
catch (DbUpdateException ex)
var ctx = svc.GetRequiredService<AppDbContext>();

// not
internal sealed class StartupTasks(IServiceProvider serviceProvider) : IHostedLifecycleService
public static IServiceCollection AddEmail(this IServiceCollection services, IConfiguration cfg)
protected override Task ExecuteAsync(CancellationToken stoppingToken)
catch (DbUpdateException e)
var db = sp.GetRequiredService<AppDbContext>();
```

Why: these types are everywhere, so one name each lets the reader know the type without a look at the declaration.

### Short names when the meaning stays clear

Shorten a name when a reader can expand it without stopping to think. Spell it out when they can't.

| Short name | Stands for |
|---|---|
| `svc`, `repo` (prefix when several are in scope: `userRepo`, `fileSvc`) | services, repositories |
| `uow` | `IUnitOfWork` |
| `cfg` | configuration |
| `dto`, `req`, `res` | input DTO, request, result/response |
| `sut` | system under test (tests only) |

A service can use the bare `svc` when it is the only service in scope and no `IServiceProvider` or `IServiceCollection` is in scope. When one of those is in scope, it takes `svc`, and the service gets a prefix: `fileSvc`.

Less common but still clear: `pwdHasher`, `tran` (`IDbContextTransaction`).

### Lambda parameter names

The method that takes the lambda already says what its parameter is. `AddOpenTelemetry(x => …)` tells the reader that `x` is the OpenTelemetry builder. So keep lambda parameter names short, and never spell out a name that the call already makes clear.

Apply these rules in order:

1. A parameter of a type from *Fixed names for common types* takes its fixed name: `svc`, `ex`, `ct`, `ctx`.
2. Use `x` for any other parameter of a single-parameter lambda. This applies on one line or many, with or without braces.
3. When `x` is taken by an outer lambda, use the shortest name that still tells what the parameter is: `o` for options, `cfg` for configuration, `b` for a builder. Never shadow `x`, and do not use these names while `x` is free.
4. When several similar things are in scope, add a short prefix: `emailCfg` and `rmqCfg`, `emailOpt` and `rmqOpt`. Do not number them (`cfg2`).
5. In a lambda with two or more parameters, apply rule 1, then give each other parameter a short name for its role: `(svc, o)`, `(ctx, next)`, `(key, value)`, `(a, b)` in a comparer.

```csharp
// write
builder.Services.AddOpenTelemetry(x =>
{
    x.ConfigureResource(b => b.AddService(serviceName));
    x.WithTracing(b => b.AddAspNetCoreInstrumentation());
});
svc.AddAuthorization(x =>
{
    x.FallbackPolicy = x.DefaultPolicy;
    x.AddPolicy(Policies.Admin, b => b.RequireRole(Roles.Admin));
});
svc.AddDbContext<AppDbContext>((sp, o) => o.UseNpgsql(sp.GetRequiredService<NpgsqlDataSource>()));   // the collection has `svc`, so the provider is `sp`
policy.Handle<HttpRequestException>(ex => ex.StatusCode is HttpStatusCode.ServiceUnavailable);

// not
builder.Services.AddOpenTelemetry(openTelemetryOptions =>
{
    openTelemetryOptions.ConfigureResource(resourceBuilder => resourceBuilder.AddService(serviceName));
    openTelemetryOptions.WithTracing(tracerProviderBuilder => tracerProviderBuilder.AddAspNetCoreInstrumentation());
});
svc.AddAuthorization(options =>
{
    options.FallbackPolicy = options.DefaultPolicy;
    options.AddPolicy(Policies.Admin, x => x.RequireRole(Roles.Admin));
});
svc.AddDbContext<AppDbContext>((serviceProvider, options) => options.UseNpgsql(serviceProvider.GetRequiredService<NpgsqlDataSource>()));
policy.Handle<HttpRequestException>(x => x.StatusCode is HttpStatusCode.ServiceUnavailable);
```

Why: a lambda parameter lives only a few lines, so a repeated long name only adds noise. A fixed name such as `ex` stays, because every C# reader expects it, as in `catch (Exception ex)`.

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

## Misc

### Named arguments for unclear arguments

Name an argument only when the call does not show what the argument means. This is usually a `bool`, `null` or a bare literal, or one argument in a long list of same-typed parameters.

Do not name an argument when the method name makes its meaning obvious, or when the method is common and well known. This applies to literals too.

```csharp
// write
cfg.AddJsonFile(path, optional: true, reloadOnChange: false);
await emailSvc.Send(to: user.Email, subject: welcomeSubject, body: welcomeBody);
Random.Shared.Next(1, 50);
str.IndexOf("asd");
new string(' ', 5);

// not
cfg.AddJsonFile(path, true, false);
Random.Shared.Next(minValue: 1, maxValue: 50);
str.IndexOf(value: "asd");
new string(c: ' ', count: 5);
```

Why: a name helps only when it tells the reader something that the call does not already say. On a well-known method it is noise.

### Argument lists: break where the sentence breaks

Split a call or a `new` only where a reader would pause. The first line reads as a statement, and the rest follows below it.

This rule does not decide two things. A call whose only argument is a lambda follows *Lambda bodies*, also when the call does not fit within the line length limit. Whether a chain splits follows *Method chains*, and the 25 characters in the first table do not apply to that.

**An argument that takes more than one line.** Handle it first:

- A lambda with braces. Its parameters stay on the line of the call (`Call(first, x =>`). The braces align with the start of the line that opens the lambda, with no extra indent when a call is chained after the lambda. A later argument follows the `}` (`}, ct);`). Break before the lambda, one level deeper, only when an earlier argument is also a lambda, or when the first line does not fit within the line length limit.
- A `new` with an initializer that takes more than one line, in a call with other arguments. Give it a local first. Where a statement can't go (an EF query lambda, a field initializer, a `: base(…)` call, an attribute), put one argument per line. When it is the only argument, it stays in the call: `Call(new Type` and then the initializer.

**A long `new` next to other arguments.** When a line gets too long, and creating an object with `new` takes up a large part of it, create the object in a local first. Leave a short `new` in the call, such as `new TimeSlot(start, end)`.

**Whether to split.** The length is the length of the line with the whole call on one line. When the call is the body of an expression-bodied member and does not fit on the signature line, that line starts with `=>`. The limit is the line length limit. Use the first row that matches:

| The call | Do |
|---|---|
| has four or more named arguments | split, even if it fits, and also when it is inside another call |
| is a log call (`Log.…`, `Logger.…`) on one line | leave it, at any length, also when it is the body of a lambda |
| is more than 25 characters over the limit | split |
| has a lambda as its last argument, and the lambda is on its own line | leave it |
| is a log call that is split, and is over the limit | keep it split, in the split form below |
| is over the limit by up to 25 characters, and has three named arguments | one line or one argument per line, both are fine. Leave the form that is there |
| fits, or is up to 25 characters over the limit | one line. Join it if it is split |

**Where to split.** Use the first row that matches:

| The call | Break |
|---|---|
| a log call | once, after the message template. The exception and the template stay on the first line, and all the values share the second line |
| the last argument is a lambda, after other arguments | see *A lambda that leaves the line of the call* below |
| one argument: a call | When that inner call has an argument that is not a plain name or a literal, give that argument a local, and use the tables again. Otherwise, or where a statement can't go, break once, after the `(`: the argument goes on the next line as a whole |
| one argument: a `new` | `Call(new Type(` stays together, and the arguments of the `new` split |
| one argument: anything else, such as a long string | no break, because it would still be long on the next line. A local for a long message is also fine, so leave one that is there |
| any other | one argument per line. This includes a positional argument that comes before named ones |

Continuation lines go one level deeper than the call. The `)` stays on the line of the last argument. Split only the outermost call: a call inside it stays on one line, unless a row above says otherwise.

**A lambda that leaves the line of the call.** The last argument is a lambda with one expression, and the call must split.

First look at the arguments before the lambda. Give a local to each one that is not a plain name (`userId`, `order.Id`) or a literal: a built string, a `new`, another call. The first line then holds only names, and each operation has its own line, in the order that it runs. If the first table now gives one line, the call goes on one line.

If the call must still split, look at the call in the lambda:

- It has an argument that is not a plain name or a literal. Give the lambda braces, and give each of these arguments a local inside the lambda. Never move them out of the lambda, because a lambda can run later and more than one time. The lambda now has braces, so it starts on the line of the call.
- All its arguments are plain names or literals, or the body is a log call, or the lambda is an expression tree, such as an EF query. Break once, before the lambda.

**A line that is still too long.** After the split, a line can still be more than 25 characters over the limit. Give the arguments that make it long a local each. Then use the tables again. A log call on one line and a lone long string stay as they are.

**Where a local goes.** A local that this rule asks for goes before the statement. When the statement is the body of a lambda, the local goes inside that lambda, and the lambda gets braces. An expression tree, such as an EF query lambda, can't hold a local, so the argument stays where it is.

**A `#pragma` between the arguments.** When the call fits, join it, and put the directives around the statement. When the call splits, the `)` stays on the line of the last argument, before `#pragma warning restore`.

```csharp
// write
var distance = Geo.Distance(from.Latitude, from.Longitude, to.Latitude, to.Longitude);   // it fits
cfg.AddJsonFile(path, optional: true, reloadOnChange: false);
await emailSvc.Send(
    to: user.Email,
    subject: welcomeSubject,
    body: welcomeBody,
    replyTo: supportEmail);   // four named arguments
await emailSvc.SendFromTemplate(user, template: welcomeTemplate, locale: user.Locale, trackOpens: false);   // three named arguments, and it fits

// write: 134 characters on one line, up to 25 over the limit, so the call goes on one line. Its `new` is short, so it needs no local
var reservation = await roomCalendar.Reserve(meetingRoom.Id, new TimeSlot(meeting.StartsAt, meeting.EndsAt), meeting.Organizer.Email);

// write: 127 characters on one line, so one line. The same call stays as it is when it already breaks before its last lambda
scheduler.Every(outboxPollInterval, x => outbox.SendPendingEmails(x.TenantId, x.BatchSize, x.RetryLimit, x.CancellationToken));
scheduler.Every(outboxPollInterval,
    x => outbox.SendPendingEmails(x.TenantId, x.BatchSize, x.RetryLimit, x.CancellationToken));

// write: a split log call has two lines, the template and the values
Log.Warning(ex, "Payment {paymentId} for order {orderId} failed with provider code {providerCode} on attempt {attempt}",
    payment.Id, order.Id, providerCode, attempt);

// write: 147 characters on one line, more than 25 over the limit. The only argument is a call with plain arguments, so it goes on the next line as a whole
var estimatedShippingCost = Math.Round(
    ShippingRates.Calculate(parcel.WeightKg, parcel.VolumeLiters, origin.CountryCode, destination.CountryCode));

// write: the only argument is a call with an argument that the reader must work out, so that argument gets a local
var payload = Encoding.UTF8.GetBytes($"{timestamp}.{requestBody}.{webhook.EndpointId}");
var signature = Convert.ToBase64String(HMACSHA256.HashData(signingKey, payload));

// write: the only argument is a long string, so it stays
throw new InvalidOperationException($"Order {order.Id} can't move from {order.Status} to {nextStatus} because shipment {shipment.Id} is closed");

// write: no pause in the list, so one argument per line. The inner call stays on one line
var invoice = await invoiceSvc.CreateInvoice(
    customer.Id,
    order.Lines,
    billing.Currency,
    clock.UtcNow.AddDays(PaymentTermDays),
    discounts.For(customer.Id, order.Total),
    ct);

// write: a lambda with braces starts on the line of the call, and a later argument follows the `}`
app.MapPost("/orders", async (CreateOrderDto dto, OrderService orderSvc, CancellationToken ct) =>
{
    var order = await orderSvc.Create(dto, ct);
    return TypedResults.Created($"/orders/{order.Id}", order);
});
await pipeline.ExecuteAsync(async pipelineCt =>
{
    await SyncOrders(pipelineCt);
    await SyncInvoices(pipelineCt);
}, ct);

// write: an earlier argument is a lambda too, so the last lambda gets its own line
app.UseWhen(ctx => ctx.Request.Path.StartsWithSegments("/internal"),
    x =>
    {
        x.UseMiddleware<InternalAuth>();
        x.UseHealthChecks("/internal/health");
    });

// write: the call in the lambda has arguments that the reader must work out, so each gets a local inside the lambda
await retryPolicy.Execute(maxAttempts, x =>
{
    var captureUrl = $"/payments/{payment.Id}/capture?attempt={x}";
    var dto = new CaptureDto(payment.Amount, idempotencyKey);
    return paymentClient.PostAsJsonAsync(captureUrl, dto, ct);
});

// write: the argument before the lambda is a call, so it gets a local. In a lambda, the local goes inside the lambda
var cacheKey = CacheKeys.ForTenant(tenant.Id, CacheRegions.RecentOrders);
var recentOrders = await cache.GetOrCreate(cacheKey, x => orderRepo.LoadRecent(tenant.Id, x.PageSize, x.CancellationToken));
svc.AddScoped(sp =>
{
    var paymentClient = sp.GetRequiredService<PaymentClient>();
    return CircuitBreaker.Create(paymentClient, failureThreshold, breakDuration, x => metrics.RecordBreakerState(x));
});

// write: one line was still too long after the split, so its long arguments got locals. Now the call fits
var range = DateRange.Between(period.Start.StartOfMonth(), period.End.EndOfMonth());
var format = ExportFormat.For(tenant.Locale, tenant.Plan);
await Task.WhenAll(exportSvc.Export(tenant.Id, range, format, ct), notifier.NotifyExportStarted(tenant.Id, ct));

// write: the call fits, so the directives go around the statement
#pragma warning disable CS0618
await legacyStore.Archive(file.Id, LegacyBuckets.Avatars);
#pragma warning restore CS0618

// write: the initializer takes more than one line, so it gets a local
var uploadOptions = new UploadOptions
{
    ContentType = file.ContentType,
    MaxSizeBytes = MaxAvatarSizeBytes,
};
await storage.Upload(avatarPath, file.Stream, uploadOptions, ct);

// write: the long `new` made the line too long, so it got a local
var deliveryAddress = new DeliveryAddressDto(
    Street: checkoutForm.Street,
    City: checkoutForm.City,
    PostalCode: checkoutForm.PostalCode);
await orderSvc.SetDeliveryAddress(orderId, deliveryAddress);

// either is fine: the same local on one line, because it is only a little over the limit
var deliveryAddress = new DeliveryAddressDto(Street: checkoutForm.Street, City: checkoutForm.City, PostalCode: checkoutForm.PostalCode);

// write: a short `new` stays in the call
var orderId = await orderSvc.Create(new CreateOrderDto(cart.Id));
await emailSvc.Send(
    to: user.Email,
    subject: welcomeSubject,
    body: new EmailBody(welcomeText, welcomeHtml),
    replyTo: supportEmail);

// not
await emailSvc.Send(to: user.Email, subject: welcomeSubject, body: welcomeBody, replyTo: supportEmail);
await emailSvc.SendFromTemplate(
    user,
    template: welcomeTemplate,
    locale: user.Locale,
    trackOpens: false);   // three named arguments, and it fits on one line
var reservation = await roomCalendar.Reserve(
    meetingRoom.Id,
    new TimeSlot(meeting.StartsAt, meeting.EndsAt),
    meeting.Organizer.Email);   // 134 characters on one line, up to 25 over the limit, so it does not split
var distance = Geo.Distance(
    from.Latitude,
    from.Longitude,
    to.Latitude,
    to.Longitude);   // fits on one line
var invoice = await invoiceSvc.CreateInvoice(customer.Id, order.Lines, billing.Currency,
    clock.UtcNow.AddDays(PaymentTermDays), discounts.For(customer.Id, order.Total), ct);   // a break in the middle of the list
Log.Warning(
    ex,
    "Payment {paymentId} for order {orderId} failed with provider code {providerCode} on attempt {attempt}",
    payment.Id,
    order.Id,
    providerCode,
    attempt);
var signInResponse = await identityClient.PostAsJsonAsync(
    tenant.SignInUrl,
    new SignInDto(
        Email: user.Email,
        Password: temporaryPassword,
        RememberMe: false),
    ct);   // the long `new` needs a local
await orderSvc.SetDeliveryAddress(
    orderId,
    new DeliveryAddressDto(Street: checkoutForm.Street, City: checkoutForm.City, PostalCode: checkoutForm.PostalCode));   // the long `new` is hard to read inside the call
await orderSvc.SetBillingContact(order.Id, new BillingContactDto(Name: "Alice Smith", Email: "alice@example.com", Country: "Norway"));   // the long `new` makes the line too long
var body = new EmailBody(welcomeText, welcomeHtml);   // a local for a short `new` adds nothing
await emailSvc.Send(
    to: user.Email,
    subject: welcomeSubject,
    body: body,
    replyTo: supportEmail);
app.MapPost("/orders",
    async (CreateOrderDto dto, OrderService orderSvc, CancellationToken ct) =>
    {
        var order = await orderSvc.Create(dto, ct);
        return TypedResults.Created($"/orders/{order.Id}", order);
    });
await storage.Upload(avatarPath, file.Stream, new UploadOptions
{
    ContentType = file.ContentType,
    MaxSizeBytes = MaxAvatarSizeBytes,
}, ct);
var signature = Convert.ToBase64String(
    HMACSHA256.HashData(signingKey, Encoding.UTF8.GetBytes($"{timestamp}.{requestBody}.{webhook.EndpointId}")));   // three calls deep
svc.AddScoped(sp => CircuitBreaker.Create(sp.GetRequiredService<PaymentClient>(), failureThreshold, breakDuration,
    x => metrics.RecordBreakerState(x)));   // `GetRequiredService` runs first, but it sits in the middle of the line
await retryPolicy.Execute(maxAttempts,
    x => paymentClient.PostAsJsonAsync($"/payments/{payment.Id}/capture?attempt={x}", new CaptureDto(payment.Amount, idempotencyKey), ct));
var dto = new CaptureDto(payment.Amount, idempotencyKey);   // outside the lambda: all the attempts now share one `dto`
await retryPolicy.Execute(maxAttempts, x => paymentClient.PostAsJsonAsync(captureUrl, dto, ct));
await Task.WhenAll(
    exportSvc.Export(tenant.Id, DateRange.Between(period.Start.StartOfMonth(), period.End.EndOfMonth()), ExportFormat.For(tenant.Locale, tenant.Plan), ct),
    notifier.NotifyExportStarted(tenant.Id, ct));
await legacyStore.Archive(
    file.Id,
#pragma warning disable CS0618
    LegacyBuckets.Avatars);
#pragma warning restore CS0618
```

Why: a reader takes in a call as one sentence. One line is the fastest to read, and a line that is a little over the limit still reads faster than a wrapped one. When the call must split, a break at its natural pause (before the values of a log call, before a lambda) keeps the first line whole. A list with no pause reads best with one argument on each line. Four or more named arguments read as a list of names and values, as the members of an initializer do. An initializer in the middle of a call hides the arguments around it, and a local gives it a name. A long `new` does the same, and with a local each statement does one thing. In the same way, a local names an argument that the reader would have to work out in the middle of a long line. Such a local stays inside its lambda, so that the code runs as often as before.

### Line breaks: start the continuation with the operator

When a condition or method chain wraps, start each continuation line with its operator (`&&`, `||`, `??`, `.Call()`).

This includes the `=>` of an expression-bodied member: when the body doesn't fit on the signature line, start the body line with `=>`, one level deeper. A lambda's `=>` stays after its parameter (`x =>`), because the parameter is short and the arrow belongs to it.

Three kinds of body keep the `=>` on the signature line:
- A collection expression with one element per line. The `[` follows the `=>` (see *Collection expressions: one line, or one element per line*).
- One `new` expression with an initializer, when `=> new()` or `=> new Type(…)` fits there. The `{` starts the next line, at the indent of the member.
- One call or one `new` whose arguments all start on the next line (one argument per line, or an only argument that is a call), when `=> Call(` or `=> new(` fits there. The arguments go one level deeper than the member, and the `)` stays on the line of the last argument. When `=> Call(` does not fit on the signature line, start the next line with `=> Call(`, and put the arguments one level deeper than that line. This does not cover a chain, or a call whose arguments stay on one line: those bodies start with `=>` on their own line.

A call whose first line ends in the middle of the argument list (`Call(first,` or `Call(first, x =>`), such as a split log call or a call with a lambda after other arguments, does not go in an expression body. Use a block body, and split the call there as *Argument lists: break where the sentence breaks* says.

```csharp
// write
public static Activity? StartActivity(string name, ActivityKind kind = ActivityKind.Internal)
    => ActivitySource.StartActivity(name, kind);
public static bool CanDownload(StoredFile file, IReadOnlyCollection<int> sharedFileIds)
    => file.IsPublic || sharedFileIds.Contains(file.Id);
private static SmtpOptions NewSmtpOptions(string host) => new()
{
    Host = host,
    Port = 2525,
    From = "noreply@example.com",
};
private static UserClaims NewClaims(string? hostedDomain) => new(
    Email: "alice@example.com",
    GivenName: "Alice",
    FamilyName: "Smith",
    EmailVerified: true,
    HostedDomain: hostedDomain);
public Task SendPasswordResetEmail(User user, string resetLink) => emailSvc.Send(
    to: user.Email,
    subject: passwordResetSubject,
    body: templates.RenderPasswordReset(user.Name, resetLink),
    replyTo: supportEmail);
public Task<InvitationResult> SendInvitationEmail(Organization organization, User invitedUser, User inviter)
    => invitationEmailSender.Send(
        to: invitedUser.Email,
        subject: invitationSubject,
        body: templates.RenderInvitation(organization.Name, inviter.Name));   // `=> invitationEmailSender.Send(` does not fit on the signature line
public Task<Report> BuildWithRetry(ReportRequest request, CancellationToken ct)
{
    return retryPolicy.Execute(maxAttempts,
        x => reportSvc.Build(request.TenantId, request.Period, request.Format, request.Locale, request.TimeZone, x, ct));
}   // the call breaks before the lambda, so it gets a block body

// not
private static SmtpOptions NewSmtpOptions(string host)
    => new()
    {
        Host = host,
        Port = 2525,
        From = "noreply@example.com",
    };
private static UserClaims NewClaims(string? hostedDomain)
    => new(
        Email: "alice@example.com",
        GivenName: "Alice",
        FamilyName: "Smith",
        EmailVerified: true,
        HostedDomain: hostedDomain);
public Task<Report> BuildWithRetry(ReportRequest request, CancellationToken ct)
    => retryPolicy.Execute(maxAttempts,
        x => reportSvc.Build(request.TenantId, request.Period, request.Format, request.Locale, request.TimeZone, x, ct));
public static Activity? StartActivity(string name, ActivityKind kind = ActivityKind.Internal) =>
    ActivitySource.StartActivity(name, kind);
public static bool CanDownload(StoredFile file, IReadOnlyCollection<int> sharedFileIds) => file.IsPublic ||
    sharedFileIds.Contains(file.Id);   // the left edge shows only this line, which reads as the whole body
```

Why: the start of each line shows its role. A leading `=>` shows where the body begins, as a leading `&&` or `.` shows that the line continues. An operator at the end of a line is easy to miss, and then part of the condition goes unread (`file.IsPublic ||` above). An initializer or a wrapped argument list does not need the leading `=>`: a `{` on the left edge, or a line that ends with `(`, already shows that the body follows.
