# C# practices

## Exceptions

### Throw `UnreachableException` for states only a bug can cause

When code reaches a state that only a bug in our own code could cause, throw `UnreachableException`.

Examples:

- An invariant is broken, e.g. an entity's tenant doesn't match the current context.
- A value is null where it can't be.
- A method is called in the wrong state.
- Data contradicts itself, e.g. the db reports a unique violation but no row matches.
- A `switch` arm can't be hit.

Give the exception a message that names the impossible state and includes the values involved. Use `?? throw new UnreachableException(...)` to get a non-null value from a nullable that can't be null.

Don't use it for bad input or for failures you expect. Those get validation errors or domain exceptions.

```csharp
// write
public int RequiredUserId => OptionalUserId ?? throw new UnreachableException("Unable to produce a required UserId");

if (file.Status is not S3FileStatus.Deleted) throw new UnreachableException("Trying to process termination of a non-deleted file");

// not: the exception type doesn't say this is a bug
_ => throw new NotSupportedException($"Unexpected value `{dow}`.")
if (_data is not null) throw new InvalidOperationException("OrgProvider is already initialized");

// not: hides the assumption, and a null fails later with no message
public int RequiredUserId => OptionalUserId!.Value;
```

Why:
- The exception type tells whoever reads the log or the code that this is a bug to fix. It isn't a request to reject or a case to handle.
- Searching for `UnreachableException` finds every invariant the code relies on.
- The message tells you which invariant broke without needing a debugger.
