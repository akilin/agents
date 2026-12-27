# General style

Readability is more important than brevity. Explicit code is better than compact code when the compact version requires a mental pause to parse. Fewer lines is not the goal; easier comprehension is.

The line length limit, wherever a rule mentions it, is `max_line_length` in the repo's `.editorconfig`. When that is `off` or not set, use 120. The limit applies to code only. Do not break lines of markdown or other prose to fit it.

Some rules let a line go a little over the limit. "A little over" means up to 25 characters, and "too long" means more than that. When a rule mentions neither, the line must fit within the limit.

## Use descriptive names, even when they get long

A name says what something does or holds, so the reader doesn't have to open the method or trace the value. It names the purpose, not every detail: errors and edge cases stay out of it.

A long name must tell the reader something that the code around it does not already say. Lambda parameters are the main exception: the call that takes the lambda gives their meaning, so keep them short. The same applies to a parameter that the method body only calls methods on, such as a configuration builder: the signature gives its meaning, so abbreviate it.

Prefer a precise long name over a short, vague one explained by a comment. Give magic values a named const or local, unless a name would add nothing to what the surrounding code already shows:

```csharp
// fine as is: a polling loop, the delay needs no name
while (!ct.IsCancellationRequested)
{
    await ProcessPendingMessages();
    await 5.Seconds.WithCancellation(ct);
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

Test code (test projects, `*.test.*` and `*.spec.*` files) has its own rules:

- Never replace a literal with a constant from production code, except an error code.
- Replace a constant from production code with a literal where the test claims something about the value: in the URL of the endpoint under test, in a boundary value (also when Arrange builds it) and in an expected value. Leave the constant where it only brings the test to its start: the route of the page that the test opens, the login of a seeded user, a configuration key.
- Use enum members (`OrderStatus.Cancelled`) and error-code constants (`HttpErrorCodes.NotFound`) everywhere. Replace a literal error code with the constant that has the same value, if the app has one.
- Do not give a name to a literal that the file uses one time: an input value, an expected value, message text, a URL or a boundary value.
- Keep each name that the test code owns, and never put its value back inline. Such a name is a local, a const or a happy-path object that the test file declares with a literal value. Two cases are common. A test asserts a value through the input that holds it (`dto.Email`). Many tests in a file share one value, such as the URL of the endpoint that they all call.
- When many tests in a file repeat one literal, move it into a const in that file.

```csharp
// write
private const string Url = "/api/users";   // the test class owns it, and its 20 tests call it
var name = new string('a', 51);
await act.Should().ThrowAsync<EmailTakenException>().WithMessage($"Email {dto.Email} is already taken.");

// not
private const string Url = ApiUrls.Users;
const int TooLongNameLength = 51;   // one test uses it one time
var name = new string('a', Limits.MaxNameLength + 1);
await act.Should().ThrowAsync<EmailTakenException>().WithMessage(ErrorMessages.EmailTaken(dto.Email));
await act.Should().ThrowAsync<EmailTakenException>().WithMessage("Email alice@example.com is already taken.");
```

Why: a test states the expected result a second time, independently of the code. A test that reads the constant the code reads compares the code with itself, so it stays green when the constant changes by mistake. A boundary value that is built from the constant moves with it, so the test passes for any limit. A value that only brings the test to its start is not a claim, so a second copy of it protects nothing. A constant that the test file declares has its own literal value, so the test stays independent. A value that is used one time is easiest to read inline. An error-code constant is a name, like an enum member: when the code is renamed or removed, a test that uses the constant fails to compile, but a fake response with the literal keeps sending the old code.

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
