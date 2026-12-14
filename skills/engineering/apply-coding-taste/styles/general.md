# General style preferences

Readability is more important than brevity.
Explicit code is better than compact code when the compact version requires a mental pause to parse.
Fewer lines is not the goal; easier comprehension is.

The line length limit, wherever a rule mentions it, is `max_line_length` in the repo's `.editorconfig`. When that is `off` or not set, use 120.

## Use descriptive names, even when they get long

A name says what something does or holds, so the reader doesn't have to open the method or trace the value. It names the purpose, not every detail: errors and edge cases stay out of it.

A long name must tell the reader something that the code around it does not already say. Lambda parameters are the main exception: the call that takes the lambda gives their meaning, so keep them short. The same applies to a parameter that the method body only calls methods on, such as a configuration builder: the signature gives its meaning, so abbreviate it.

Prefer a precise long name over a short, vague one explained by a comment. Give magic values a named const or local, unless a name would add nothing to what the surrounding code already shows:

```csharp
// fine as is: a polling loop, the delay needs no name
while (!ct.IsCancellationRequested)
{
    await ProcessPendingMessages();
    await 5.Seconds(ct);
}
```

```csharp
// write
await DeleteUploadsThatNeverCompleted();
var isFirstLogin = existingUser is null;
if (isFirstLogin && ...) ...
const int OwnerIdOfUnownedItems = -1;

// not
await Cleanup();   // deletes uploads that never completed
if (existingUser is null && ...) ...
if (ownerId is -1) ...
```

This rule does not apply to test code (test projects, `*.test.*` and `*.spec.*` files). There, leave every literal where it is: input values, expected values, message text, URLs and boundary values. Never move one into a named const, and never replace one with a constant from production code.

```csharp
// leave as is
var name = new string('a', 51);
await act.Should().ThrowAsync<EmailTakenException>().WithMessage($"Email {dto.Email} is already taken.");

// never
const int TooLongNameLength = 51;
var name = new string('a', Limits.MaxNameLength + 1);
await act.Should().ThrowAsync<EmailTakenException>().WithMessage(ErrorMessages.EmailTaken(dto.Email));
```

Why: a test states the expected result a second time, independently of the code. A test that reads the constant the code reads compares the code with itself, so it stays green when the constant changes by mistake. An inline literal also lets the reader see the value without a jump to another line or file.

Some prefixes carry fixed meanings:
- `ThrowIf…` throws if the check fails, and returns the value so checks can chain.
- `Ensure…` checks a rule and throws if it's broken; it returns nothing.
- `GetRequired…` fetches something and throws if it's missing.
- `Is` / `Has` / `Can` start booleans.

Exception: keep the name `ok` for the success flag of a request (an HTTP call, or a call that wraps one), when that call sets it in the same statement. The call says what succeeded, and a longer name would be a guess.

## Prefer positive conditions over negated ones

Every negation adds a mental step, and in a condition with several terms they compound. When a condition can be written either way, state what is true, and name boolean members positively.

```csharp
// prefer
if (name.HasValue) ...
if (user.IsActive) ...

// over
if (!string.IsNullOrWhiteSpace(name)) ...
if (!user.IsDisabled) ...
```

Keep a negation in a guard, where it keeps the main path flat: a guard that throws (`if (!user.CanEdit(doc)) throw ...;`) or a guard on a `Try…` call (`if (!cache.TryGetValue(key, out var entry)) return null;`), with the main path after it. `is not null` and `is not X` read fine there too: the negation is a word right next to what it negates.

When exactly one statement follows the `if`, it is not a guard. *Two-way endings: no negation* in `control-flow.md` says what to do there.

## Name long conditions with locals

When the reader would have to work out what a condition computes before seeing what it means, assign it to a local named for the meaning. The `if` then reads as a sentence, and each local is a place for a breakpoint.

```csharp
// prefer
var isTrialOver = user.TrialStartedAt + TrialLength < now;
if (isTrialOver) ...

// over
if (user.TrialStartedAt + TrialLength < now) ...
```

If the expression combines several separate facts, give each fact its own local and combine the locals.

```csharp
// prefer
var isOversized = image.Width > MaxSize || image.Height > MaxSize;
var isThumbnailStale = image.ThumbnailId is null || image.ThumbnailVersion < CurrentThumbnailVersion;
if (isOversized && isThumbnailStale) RegenerateThumbnail(image);

// over
if ((image.Width > MaxSize || image.Height > MaxSize)
    && (image.ThumbnailId is null || image.ThumbnailVersion < CurrentThumbnailVersion))
{
    RegenerateThumbnail(image);
}
```

If the condition is the method's whole result, use *One early return per case* in `control-flow.md` instead.

## Group digits in long number literals

In languages with a digit separator (C#, Java, Kotlin, JavaScript/TypeScript, Python, Rust, Go, Swift), group number literals of five or more digits in threes, so the reader sees the magnitude without counting zeros.

```csharp
// write
const int MaxUploadBytes = 10_000_000;
var timeout = TimeSpan.FromMilliseconds(30_000);

// not
const int MaxUploadBytes = 10000000;
var timeout = TimeSpan.FromMilliseconds(30000);
```

Leave numbers that are identifiers or codes rather than amounts as written: years, ports, error codes and IDs (`2024`, `65535`).
