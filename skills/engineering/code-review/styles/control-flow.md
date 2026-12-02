# Control flow

## Flat guard clauses

Check preconditions first and exit early, so the method reads as a vertical checklist followed by the main path.

## A guard with a single statement goes on one line, with no braces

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

## One early return per case, not one compound condition

When the result depends on several alternative conditions, give each its own `if (...) return ...;` and let the code that falls through handle what's left: compute the result, or throw. Don't fold them into one `&&`/`||` expression, especially one built from negations.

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

The same applies when the leftover case is a failure:

```csharp
// write
private async Task EnsureWriteAccessToGroup(int groupId)
{
    if (_identity.IsTenant) return;
    if (await _groupRepo.UserHasWriteAccessToGroup(_identity.UserId, groupId)) return;
    throw new NotFoundException(ErrorCodes.Groups.NoWriteAccessToTheGroup);
}

// not
private async Task EnsureWriteAccessToGroup(int groupId)
{
    if (!_identity.IsTenant && !await _groupRepo.UserHasWriteAccessToGroup(_identity.UserId, groupId))
        throw new NotFoundException(ErrorCodes.Groups.NoWriteAccessToTheGroup);
}
```

Why:
- Each line states one case positively. The compound form describes the leftover case as "not this and not that", so the reader has to invert it to learn when the check passes.
- The reader can stop at the first line that matches. A single expression has to be parsed whole before it tells you anything.
- The order of checks is visible: cheap checks first, the expensive call last, only reached when needed (tenants never reach the database query). In the compound form that depends on short-circuiting, which is easy to break by reordering terms.
- Each case can be commented, debugged, diffed or deleted on its own.

A short condition with no negations, like `if (a && b)`, stays as it is. Apply this once there are three or more terms, negations, mixed `&&`/`||`, or an `await` inside the condition.

## Keep `else` when the two branches are peers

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

## Assign to `res`, then return it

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

## Ternaries: one simple choice between two values

Use a ternary only to pick one of two values with one simple check (a name, one comparison or one call), where each branch is a short expression and the whole thing fits on one line. Neither branch has side effects.

```csharp
// write
SslMode = env.IsDevelopment() ? SslMode.Allow : SslMode.Require;
```

When it has to wrap, use three lines with `?` and `:` leading:

```csharp
var url = ownerId.HasValue
    ? ApiUrlHelper.CreateAnimalForClient(ownerId.Value)
    : ApiUrlHelper.AnimalsBaseUrl;
```

Why: a reader can take in one `?:` at a glance. Each extra level makes them track which branch they're in, and a long or nested ternary hides mistakes, such as a copy-pasted condition that checks the wrong field.
