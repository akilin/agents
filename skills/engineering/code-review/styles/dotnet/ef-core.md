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

In `IEntityTypeConfiguration<T>.Configure`, name the `EntityTypeBuilder<T>` parameter after the entity, in camelCase.

```csharp
// write
public void Configure(EntityTypeBuilder<User> user)
{
    user.HasIndex(x => x.Email).IsUnique();
}

// not
public void Configure(EntityTypeBuilder<User> builder)
{
    builder.HasIndex(x => x.Email).IsUnique();
}
```

Why: every call reads as a sentence about the entity (`user.HasIndex`).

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

## Raw SQL

### Complex SQL: a chain of CTEs, each named in snake_case after the rows it holds

Break a complex query into a `WITH` chain. Each CTE does one step, and its name says which rows it holds. The final `SELECT` only combines named sets.

```sql
-- write
with orders_from_last_30_days as (
    select customer_id, total from orders
    where created_at > now() - interval '30 days'
),
customers_over_spending_limit as (
    select customer_id from orders_from_last_30_days
    group by customer_id having sum(total) > @spendingLimit
)
select customers.id, customers.name
from customers_over_spending_limit
join customers on customers.id = customers_over_spending_limit.customer_id

-- not
with recentOrders as (...),
result as (...)
select c.id, c.name from result r join customers c ...
```

Why: each step can be read and run on its own. snake_case matches the surrounding table and column names.

### Values go in parameters; interpolate only constants

Bind every runtime value as a parameter, using `new NpgsqlParameter<T>(name, value)`. Interpolate only compile-time constants: enum values cast to `int`, `const` strings, and table or constraint names exposed by entity configurations.

For an optional filter, interpolate the fragment conditionally and add its parameter under the same condition. For `LIKE`, put the wildcards in the parameter value, not in the SQL.

```csharp
// write
var sql = $"""
    select id, name from users
    where status = {(int)UserStatus.Active}
    {(hasNameFilter ? "and name like @nameFilter" : "")}
    """;
await using var cmd = dataSource.CreateCommand(sql);
if (hasNameFilter) cmd.Parameters.Add(new NpgsqlParameter<string>("nameFilter", $"%{nameFilter}%"));

// not
var sql = $"select ... where name like '%{nameFilter}%'";
```

Why: parameters rule out injection and let Postgres reuse the plan. The generic `NpgsqlParameter<T>` takes the database type from `T` and avoids boxing.
