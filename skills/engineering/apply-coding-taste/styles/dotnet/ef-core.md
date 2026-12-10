# EF Core style preferences

## Entities

### Foreign key id directly above its navigation property

Declare each foreign key id on the line directly above its navigation property, and separate each pair from surrounding properties with a blank line. Don't collect navigations at the bottom of the class.

```csharp
// write
public class Order
{
    public string? Notes { get; private set; }

    public int CustomerId { get; private set; }
    public Customer Customer { get; private set; }

    public int? CouponId { get; private set; }
    public Coupon? Coupon { get; private set; }
}

// not
public class Order
{
    public string? Notes { get; private set; }
    public int CustomerId { get; private set; }
    public int? CouponId { get; private set; }

    public Customer Customer { get; private set; }
    public Coupon? Coupon { get; private set; }
}
```

Why: the id and navigation describe one relationship, so you read it, nullability included, in one place.

### EF-only constructor: `private`, last in the class, CS8618 pragma

Every real constructor initializes all members. EF still needs a parameterless one: make it `private`, put it at the bottom of the class, and wrap it in a pragma that disables only CS8618, with this exact comment.

```csharp
// write
#pragma warning disable CS8618 // EF Core materialization only: every other constructor initializes all members
    private User() { }
#pragma warning restore CS8618

// not
#nullable disable
    [Obsolete] protected User() { }
#nullable enable

public string Email { get; private set; } = null!;   // silences the warning instead
```

## Configuration

### Entity type configurations: name the builder after the entity

In `IEntityTypeConfiguration<T>.Configure`, name the `EntityTypeBuilder<T>` parameter after the entity, in camelCase. Keep a short entity name as it is: `user`, `order`. Abbreviate a long one, but only so far that a reader can still expand each part without stopping to think: `pwdResReq` for `PasswordResetRequest`, `notifSetting` for `NotificationSetting`. This rule overrides *Use descriptive names, even when they get long* in `general.md`.

```csharp
// write
public void Configure(EntityTypeBuilder<User> user)
{
    user.HasIndex(x => x.Email).IsUnique();
}

public void Configure(EntityTypeBuilder<PasswordResetRequest> pwdResReq)
{
    pwdResReq.HasKey(x => x.Token);
    pwdResReq.Property(x => x.Token).HasMaxLength(TokenLength);
    pwdResReq.HasIndex(x => x.ExpiresAt);
}

// not
public void Configure(EntityTypeBuilder<User> builder)
{
    builder.HasIndex(x => x.Email).IsUnique();
}

public void Configure(EntityTypeBuilder<PasswordResetRequest> passwordResetRequest)
{
    passwordResetRequest.HasKey(x => x.Token);
    passwordResetRequest.Property(x => x.Token).HasMaxLength(TokenLength);
    passwordResetRequest.HasIndex(x => x.ExpiresAt);
}
```

Why: every call reads as a sentence about the entity (`user.HasIndex`). The type in the signature already spells out the entity, and the body is only a list of calls on the builder. The body should focus on the methods called, so a long parameter name repeated on every line only adds noise.

## Queries

### Include chains: indent `ThenInclude` under its `Include`

Indent each `ThenInclude` one level under the `Include` it continues. Keep every `Include` at the chain's base level.

```csharp
// write
.Include(x => x.Order)
    .ThenInclude(x => x.Customer)
.Include(x => x.Product)

// not
.Include(x => x.Order)
.ThenInclude(x => x.Customer)
.Include(x => x.Product)
```

Why: the indentation shows the include tree.
