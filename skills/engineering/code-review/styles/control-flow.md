# Control flow

## Flat guard clauses

Check preconditions first and exit early, so the method reads as a vertical checklist followed by the main path.

## A guard with a single statement goes on one line, with no braces

```csharp
// write
if (dto is null) throw ...;

// not
if (dto is null)
{
    throw ...;
}
```

## One early return per case, not one compound condition

When the result depends on several alternative conditions, give each its own `if (...) return ...;` and let the fall-through handle what's left: compute the result, or throw. Don't fold them into one `&&`/`||` expression, especially one built from negations.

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

Why:
- Each line states one case positively. The compound form describes the leftover as "not this and not that", which the reader has to invert.
- The reader can stop at the first matching line instead of parsing the whole expression.
- Check order is visible: cheap checks first, the expensive call last (admins never reach the query). The compound form relies on short-circuiting, which reordering terms easily breaks.
- Each case can be commented, debugged, diffed or deleted on its own.

A short condition with no negations, like `if (a && b)`, stays as it is. Apply this at three or more terms, negations, mixed `&&`/`||`, or an `await` inside the condition.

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
var res = new UserDto(user);
return res;

// not: a peer branch disguised as a guard
if (order.IsPaid)
{
    await Ship(order);
    return;
}
await SendPaymentReminder(order);
```

Why: the shape tells the reader which case it is. A lone `if` means a precondition; `if`/`else` means two equal outcomes.

## Assign to `res`, then return it

Assign the returned value to a local, even when the `return` is on the next line.

```csharp
// write
var res = await client.Get(id);
return res;

// not
return await client.Get(id);
```

Why: there's a place for a breakpoint, and every method has the same shape.

Exception: an expression-bodied member that only delegates (`=> repo.GetById(id);`).

## Ternaries: one simple choice between two values

Use a ternary only to pick one of two values with one simple check (a name, one comparison or one call), where each branch is short, has no side effects, and the whole fits on one line.

```csharp
// write
var sslMode = isDevelopment ? SslMode.Allow : SslMode.Require;
```

When it has to wrap, use three lines with `?` and `:` leading:

```csharp
var redirectUrl = user.HasCompletedOnboarding
    ? BuildDashboardUrl(user.Id)
    : BuildOnboardingUrl(user.Id);
```

Why: one `?:` reads at a glance. Each extra level makes the reader track which branch they're in, and a long or nested ternary hides mistakes, such as a copy-pasted condition checking the wrong field.
