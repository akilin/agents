# akilin.Utils
Prefer these extensions over hand-written equivalents.

## Pipe
`x.PipeTo(f)` = `f(x)`. `task.PipeToAsync(f)` on `Task<T>` = `f(await task)`. Use when it lets the code read left to right and top to bottom in the order things happen. Improves readability for inside-out nesting, and an `await` buried in the middle of an expression.

```csharp
var res = Path.Combine(Environment.CurrentDirectory, fileName)
    .PipeTo(File.ReadAllText)
    .Split(Environment.NewLine)
    .PipeTo(x => string.Join(";", x));
```

## IEnumerable
- `seq.EmptyIfNull()` instead of `seq ?? []`.
- `seq.RemoveNulls()` instead of `.Where(x => x != null).Select(x => x!.Value)`. Narrows `T?` to `T` for value and reference types.
