# EF Core style preferences

## Configuration

### Entity type configurations: name the builder after the entity

In `IEntityTypeConfiguration<T>.Configure`, name the `EntityTypeBuilder<T>` parameter after the entity type, in camelCase.

```csharp
// write
public void Configure(EntityTypeBuilder<User> user)
{
    user.HasIndex(x => x.Email).IsUnique();
    user.Property(x => x.Name).HasMaxLength(200);
}

// not
public void Configure(EntityTypeBuilder<User> builder)
{
    builder.HasIndex(x => x.Email).IsUnique();
}
```

Why: every call then reads as a sentence about the entity (`user.HasIndex`).
