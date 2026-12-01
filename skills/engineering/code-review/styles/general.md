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
