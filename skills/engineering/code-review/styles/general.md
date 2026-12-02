# General style preferences

Readability is more important than brevity.

## Use descriptive names, even when they get long

A name says what something does or holds, so the reader doesn't have to open the method or trace the value. It names the purpose, not every detail: errors and edge cases stay out of it.

Prefer a precise long name over a short, vague one explained by a comment. Give magic values a named const or local.

```csharp
// write
await DeleteUploadsThatNeverCompleted();
var isFirstLogin = existingUser is null;
if (isFirstLogin && ...) ...
const int OwnerIdOfUnownedItems = -1;

// not
await Cleanup();   // deletes uploads that never completed
if (existingUser is null && ...) ...
if (ownerId == -1) ...
```

Some prefixes carry fixed meanings:
- `ThrowIf…` throws if the check fails, and returns the value so checks can chain.
- `Ensure…` checks a rule and throws if it's broken.
- `GetRequired…` fetches something and throws if it's missing.
- `Is` / `Has` / `Can` start booleans.

## Prefer positive conditions over negated ones

Every negation adds a mental step. One `!` is cheap; in a condition with several terms, the reader has to invert each negated term and then work out the whole.

When a condition can be written either way, state what is true. Name boolean members positively. For long combinations, see *Name long conditions with locals*.

```csharp
// prefer
if (name.HasValue) ...
if (user.IsActive) ...

// over
if (!string.IsNullOrWhiteSpace(name)) ...
if (!user.IsDisabled) ...
```

A preference, not a hard rule. Keep a negation when it's the most natural phrasing, such as a guard that throws (`if (!user.CanEdit(doc)) throw ...;`). `is not null` and `is not X` read fine: the negation is a word right next to what it negates.

## Name long conditions with locals

When the reader would have to work out what a condition computes before seeing what it means, assign it to a local named for the meaning. The `if` then reads as a sentence.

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
    RegenerateThumbnail(image);
```

Why: the name says what the condition means, so the reader doesn't derive it. Each local is also a place for a breakpoint.

If the condition is the method's whole result, use *One early return per case* in `control-flow.md` instead.
