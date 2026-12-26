---
description: Conventions for Entity Framework Core persistence.
applyTo: '**/*.cs'
---
### EF Core
- The default `DeleteBehavior` is `ClientNoAction`. Configure `Cascade` or `SetNull` on each relationship that needs it.
- Around the `private` parameterless constructor that EF needs, disable only CS8618 with a `#pragma`.
