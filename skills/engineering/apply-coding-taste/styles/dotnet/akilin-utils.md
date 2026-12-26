# akilin.Utils
Prefer these extensions over hand-written equivalents.

## Pipe
`x.PipeTo(f)` = `f(x)`. Use it when it lets the code read left to right and top to bottom in the order things happen. It improves readability for inside-out nesting.

```csharp
var res = Path.Combine(Environment.CurrentDirectory, fileName)
    .PipeTo(File.ReadAllText)
    .Split(Environment.NewLine)
    .PipeTo(x => string.Join(";", x));
```

### Awaited values: `PipeToAsync` for one step

`task.PipeToAsync(f)` on `Task<T>` = `f(await task)`. Use it when one step that is not async turns the awaited value into the result. For everything else, such as a second step, an async step or an assertion, put the awaited value in a named local, as *Awaited values* in [dotnet.md](dotnet.md) says. Leave a named local that is already there.

```csharp
// write: one step
var users = await repo.GetActive().PipeToAsync(x => x.ToList());
var client = await sessions.Start(email).PipeToAsync(sessions.CreateClient);

// write: more than one step
var email = await CreateUser();
var token = await sessions.Start(email);
var client = sessions.CreateClient(token);

// not
var users = (await repo.GetActive()).ToList();
var client = sessions.CreateClient(await sessions.Start(email));
var client = sessions.CreateClient(await sessions.Start(await CreateUser()));
```

Why: the reader sees the steps in the order they happen. `PipeToAsync` has no overload for an async step, so a chain needs a second `await`.

## IEnumerable
- `seq.EmptyIfNull()` instead of `seq ?? []`.
- `seq.RemoveNulls()` instead of `.Where(x => x != null).Select(x => x!.Value)`. Narrows `T?` to `T` for value and reference types.
