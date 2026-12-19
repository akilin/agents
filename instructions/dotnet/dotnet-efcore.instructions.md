---
description: Conventions for Entity Framework Core persistence.
applyTo: '**/*.cs'
---
### EF Core
- Configure entities via `IEntityTypeConfiguration<T>` classes, never via attributes on the entity class.
- The default `DeleteBehavior` is `ClientNoAction`. Configure `Cascade` or `SetNull` on each relationship that needs it.
