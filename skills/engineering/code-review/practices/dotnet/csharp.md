# C# practices

## Exceptions

### Throw `UnreachableException` for states only a bug can cause

When code reaches a state that only a bug in our own code could cause, throw `UnreachableException`:

- A broken invariant, e.g. a child whose `ParentId` doesn't match the parent holding it.
- A null where there can't be one.
- A method called in the wrong state.
- Self-contradicting data, e.g. the db reports a unique violation but no row matches.
- A `switch` arm that can't be hit.

The message names the impossible state and the values involved. Use `?? throw new UnreachableException(...)` to get a non-null value from a nullable that can't be null.

Not for bad input or expected failures: those get validation errors or domain exceptions.

```csharp
// write
if (file.Status is not FileStatus.Deleted) throw new UnreachableException("Unable to process termination of non-deleted file");

// not: the type doesn't say this is a bug
_ => throw new NotSupportedException($"Unexpected value {x}")
if (_initialized) throw new InvalidOperationException("Already initialized");

// not: hides the assumption; a null fails later with no message
public int RequiredUserId => UserId!.Value;
```

Why:
- The type tells whoever reads the log or code that this is a bug to fix, not input to reject or a case to handle.
- Searching for `UnreachableException` finds every invariant the code relies on.
- The message says which invariant broke without a debugger.
