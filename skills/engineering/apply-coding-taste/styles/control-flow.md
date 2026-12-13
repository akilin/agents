# Control flow

## Flat guard clauses

Check preconditions first and exit early, so the method reads as a checklist followed by the main path.

A single-statement `if` with no `else` that fits on one line has no braces. It fits when the whole statement stays within the line length limit. The limit is `max_line_length` in the repo's `.editorconfig`. When that is `off` or not set, use 120. If it does not fit, put the statement in braces and leave a blank line after them.

An `if` with an `else if` or `else` has braces on every branch, even when each branch fits on one line.

```csharp
// write
if (dto is null) throw ...;

if (ex.InnerException is PostgresException pgEx
    && pgEx.SqlState is PostgresErrorCodes.UniqueViolation
    && pgEx.ConstraintName is EmailConstraint)
{
    throw new DuplicateEmailException(email);
}

throw;

// write: a chain has braces on every branch
if (address.IsNullOrWhiteSpace())
{
    builder.AddError("is required", key);
}
else if (!EmailValidator.Validate(address))
{
    builder.AddError("must be a valid email address", key);
}

// not
if (dto is null)
{
    throw ...;
}

// not: a chain without braces
if (address.IsNullOrWhiteSpace()) builder.AddError("is required", key);
else if (!EmailValidator.Validate(address)) builder.AddError("must be a valid email address", key);
```

Why: braces show where a wrapped condition ends. `dotnet format` also requires them under `csharp_prefer_braces = when_multiline`. In a chain, braces show where each branch starts and ends.

## One early return per case, not one compound condition

When the result depends on several alternative conditions, give each its own `if (...) return ...;` and let the fall-through handle what's left: compute the result, or throw. Don't fold them into one `&&`/`||` expression.

Apply this when the condition has three or more terms, a negation, mixed `&&`/`||`, or an `await`. A short positive condition like `if (a && b)` stays as it is.

Exception: keep the terms together when they express one fact. Typical case: a type pattern and checks on the variable it binds, which together answer one question ("is this a unique violation on constraint X?"). Put one term per line. Ask yourself: can you name the whole expression with one name? If so, it is one fact. If you need "and" to name it, the terms are separate cases, so split them.

```csharp
// write
bool IsReminderDue(Invoice invoice)
{
    if (invoice.IsPaid) return false;
    if (invoice.HasOptedOutOfReminders) return false;
    return invoice.IsOverdue;
}

// not
bool IsReminderDue(Invoice invoice) => !invoice.IsPaid && !invoice.HasOptedOutOfReminders && invoice.IsOverdue;
```

The same applies when the leftover case is a failure:

```csharp
// write
async Task EnsureCanEdit(int docId)
{
    if (user.IsAdmin) return;
    if (await repo.CanEdit(user.Id, docId)) return;
    throw new ForbiddenException();
}

// not
if (!user.IsAdmin && !await repo.CanEdit(user.Id, docId)) throw new ForbiddenException();
```

An example of the exception:

```csharp
// write: three terms, one fact (IsUniqueViolation X)
return ex.InnerException is PostgresException pgEx
    && pgEx.SqlState is PostgresErrorCodes.UniqueViolation
    && pgEx.ConstraintName == constraintName;

// not: the split breaks one fact into three cases and adds negations
if (ex.InnerException is not PostgresException pgEx) return false;
if (pgEx.SqlState is not PostgresErrorCodes.UniqueViolation) return false;
return pgEx.ConstraintName == constraintName;
```

Why:
- Each line states one case positively. The compound form describes the leftover as "not this and not that", which the reader has to invert.
- The reader can stop at the first matching line instead of parsing the whole expression.
- Check order is visible: cheap checks first, the expensive call last (admins never reach the query). The compound form relies on short-circuiting, which reordering terms easily breaks.
- Each case can be commented, debugged, diffed or deleted on its own.

## Keep `else` when the two branches are peers

If two outcomes carry equal weight, write `if`/`else`, even when each ends in a `return`. Guards never get an `else`.

```csharp
// write: two equal outcomes
if (order.IsPaid)
{
    await Ship(order);
}
else
{
    await SendPaymentReminder(order);
}

// write: guard, then the main path
if (user is null) return null;
return new UserDto(user);

// not: a peer branch disguised as a guard
if (order.IsPaid)
{
    await Ship(order);
    return;
}

await SendPaymentReminder(order);
```

Why: the shape tells the reader which case it is. A lone `if` means a precondition; `if`/`else` means two equal outcomes.

## Return the expression; use `res` only for data you can't see

Return the expression directly by default. Assign it to `var res` first only when both are true:

- The value comes from work that the code does not show: a database query, a response from an external service, or a computation of several steps.
- Someone would look at the value while debugging: an entity, a DTO, a list. Infrastructure objects and opaque values do not count: clients, connections, hashes, byte arrays, row counts, booleans.

```csharp
// write: query result, worth a breakpoint
var res = await ctx.Orders.Where(x => x.CustomerId == customerId).ToListAsync(ct);
return res;

// write: the expression already shows the value
return new UserDto { Id = user.Id, Email = user.Email };
return $"{user.FirstName} {user.LastName}";
return order.Total > limit;
return user?.Email;
return builder.Build();
return TypedResults.Ok();

// write: nobody looks at the value
return factory.CreateClient();
return hasher.Hash(password);
return await ctx.SaveChangesAsync(ct);

// not
var res = new UserDto { Id = user.Id, Email = user.Email };
return res;
```

Never add a `res` in each branch. Each branch returns its own expression:

```csharp
// write
if (order.IsPaid)
{
    return BuildReceipt(order);
}
else
{
    return BuildInvoice(order);
}
```

Why: a `res` local is worth its line only when it gives a breakpoint for a value that the reader can't see. If the expression already shows the value, or nobody will look at it, the local is noise. If you are not sure, return directly.

Use `yield return` in a method that returns `IEnumerable<T>` or `IAsyncEnumerable<T>`. Do not build a `res` collection.

## Ternaries: one choice that reads at a glance

Use a ternary to pick one of two values, and only when the reader can take it in at a glance. If they can't, use `if`.

- **Never nest.** One ternary holds one decision. It has no second ternary and no `??` inside it.
- **One test.** The condition is a name, one comparison, one pattern or one call. Give a compound condition a name in a local first.
- **Short branches.** Each branch is a value or one call, with no side effects.
- **No failure branch.** When one outcome is a failure, write it as an `if` guard.

Exception: keep `condition ? value : throw …` where there is no block for a guard. There are two such places:

- a field or property initializer
- an expression-bodied member whose whole body is that ternary. It returns the value or throws, and a block body says nothing more.

If it doesn't fit on one line, use three lines with `?` and `:` leading.

```csharp
// write
var sslMode = isDevelopment ? SslMode.Allow : SslMode.Require;

var redirectUrl = user.HasCompletedOnboarding
    ? BuildDashboardUrl(user.Id)
    : BuildOnboardingUrl(user.Id);

// write: the compound condition has a name
var isShippingFree = order.Total > FreeShippingLimit && order.IsDomestic;
var fee = isShippingFree ? 0 : ShippingFee;

// write: a branch uses `seconds`, so the condition can't move to a local
var timeout = value is string text && int.TryParse(text, out var seconds)
    ? TimeSpan.FromSeconds(seconds)
    : DefaultTimeout;

// write: the exception, the whole body returns the value or throws
public static T ThrowIfInvalidEnum<T>(this T val, string field) where T : struct, Enum
    => Enum.IsDefined(val) ? val : throw new FieldErrorException(ParamErrorCodes.InvalidValue, field);

// write: the failure is a guard, and `??` stands alone
if (user is null) throw new NotFoundException();
return user.DisplayName ?? user.Email;

// not: a compound condition
var fee = order.Total > FreeShippingLimit && order.IsDomestic ? 0 : ShippingFee;

// not: a failure branch, and the other branch holds a `??`
return user is null
    ? throw new NotFoundException()
    : user.DisplayName ?? user.Email;
```

Why: one `?:` reads at a glance. Each extra level makes the reader track which branch they're in, and a long or nested ternary hides mistakes, such as a copy-pasted condition checking the wrong field.
