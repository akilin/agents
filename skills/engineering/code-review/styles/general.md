# General style preferences

Readability is more important than brevity.

## Name by meaning, even when the name gets long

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
- `GetRequired…` throws when the thing is missing
- `Is` / `Has` / `Can` start booleans.

## Prefer positive conditions over negated ones

Code is read far more often than it's written, and every negation adds a mental step for the reader. One `!` is cheap. In a condition that combines several terms, the reader has to invert each negated term and then work out what the whole expression means.

So when a condition can be written either way, prefer the form that states what is true. Prefer naming boolean members positively. For a long combination of checks, see *Name long conditions with locals* below.

```csharp
// prefer
if (str.HasValue) ...
if (user.IsActive) ...

// over
if (!string.IsNullOrWhiteSpace(str)) ...
if (!user.IsDisabled) ...
```

This is a preference, not a hard rule. Keep a negation when it's the most natural way to say something, such as a guard that throws when a check fails (`if (!user.CanEdit(doc)) throw ...;`). `is not null` and `is not X` read fine too, because the negation is a word placed right next to what it negates.

## Name long conditions with locals

When the reader would have to work out what a condition computes before they can see what it means, assign it to a local whose name states the meaning. The `if` then reads as a sentence, and the details are there for anyone who needs them.

```csharp
// prefer
var canSignIn = !user.IsDisabled && !user.IsLocked && !user.MustResetPassword;
if (canSignIn) ...

// over
if (!user.IsDisabled && !user.IsLocked && !user.MustResetPassword) ...
```

If the expression actually computes a few separate facts and then combines them, give each fact its own local and combine the locals in the condition.

```csharp
// prefer
var isImage = file.ContentType is "image/png" or "image/jpeg" or "image/webp";
var isLargerThanThumbnail = file.Width > ThumbnailSize || file.Height > ThumbnailSize;
var needsNewThumbnail = file.ThumbnailId is null || file.ThumbnailVersion < CurrentThumbnailVersion;
if (isImage && isLargerThanThumbnail && needsNewThumbnail) await GenerateThumbnail(file);

// over
if (file.ContentType is "image/png" or "image/jpeg" or "image/webp"
    && (file.Width > ThumbnailSize || file.Height > ThumbnailSize)
    && (file.ThumbnailId is null || file.ThumbnailVersion < CurrentThumbnailVersion))
    await GenerateThumbnail(file);
```

Why: the name tells the reader what the condition means, so they don't have to derive it from the expression. Each local is also a place to put a breakpoint and inspect the value.

If the condition is the method's whole result, use *One early return per case* in `control-flow.md` instead.
