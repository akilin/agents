---
description: Conventions for Entity Framework Core persistence.
applyTo: '**/*.cs'
---
### EF Core
- Configure entities via `IEntityTypeConfiguration<T>` classes.
- The default `DeleteBehavior` is `ClientNoAction`. Configure `Cascade` or `SetNull` on each relationship that needs it.
