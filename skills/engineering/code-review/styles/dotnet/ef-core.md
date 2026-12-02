# EF Core style preferences

## Entities

### Foreign key id directly above its navigation property

Declare each foreign key id on the line directly above its navigation property, and separate each pair from the surrounding properties with a blank line. Don't collect navigation properties at the bottom of the class.

```csharp
// write
public class Appointment : BaseEntity<int>
{
    public Instant StartsAt { get; private set; }
    public string? Notes { get; private set; }

    public int ClientId { get; private set; }
    public Client Client { get; private set; }

    public int? AnimalId { get; private set; }
    public Animal? Animal { get; private set; }
}

// not
public class Appointment : BaseEntity<int>
{
    public Instant StartsAt { get; private set; }
    public string? Notes { get; private set; }
    public int ClientId { get; private set; }
    public int? AnimalId { get; private set; }

    public Client Client { get; private set; }
    public Animal? Animal { get; private set; }
}
```

Why: the id and the navigation describe one relationship, so you read it, nullability included, in one place.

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

## Queries

### Include chains: indent `ThenInclude` under its `Include`

Indent each `ThenInclude` one level under the `Include` it continues. Keep every `Include` at the chain's base level.

```csharp
// write
.Include(x => x.Appointment)
    .ThenInclude(x => x.Client!)
    .ThenInclude(x => x.User)
.Include(x => x.Animal)

// not
.Include(x => x.Appointment)
.ThenInclude(x => x.Client!)
.ThenInclude(x => x.User)
.Include(x => x.Animal)
```

Why: the indentation shows the include tree, so you can see which navigation each `ThenInclude` hangs off.

## Raw SQL

### Complex SQL: a chain of CTEs, each named in snake_case after the rows it holds

Break a complex query into a `WITH` chain. Each CTE does one step, and its name says which rows it holds: `groups_where_user_is_member`, `group_members_to_which_user_has_access`. The final `SELECT` then only combines named sets, and reads as a sentence.

```sql
-- write
with recursive groups_where_user_is_manager as (
    select tenant_id, group_id as id from group_managers
    where tenant_id = @tenantId and user_id = @userId
),
groups_where_user_has_write_access as (
    select tenant_id, id from groups_where_user_is_manager
    union
    select g.tenant_id, g.id
    from groups g
    join groups_where_user_has_write_access parent
        on parent.tenant_id = g.tenant_id and parent.id = g.parent_group_id
),
group_members_to_which_user_has_access as (
    select gm.tenant_id, gm.user_id from groups_where_user_has_write_access g
    join group_members gm on gm.tenant_id = g.tenant_id and gm.group_id = g.id
)
select u.id, u.first_name, u.last_name
from group_members_to_which_user_has_access x
join users u on u.tenant_id = x.tenant_id and u.id = x.user_id

-- not
with recursive managedGroups as (...),
result as (...)
select u.id, u.first_name, u.last_name from result r join users u ...
```

Why: each step can be read, and run, on its own, and the name says what it returns without reading its body. snake_case matches the table and column names around it.

### Values go in parameters; interpolate only constants

Bind every runtime value as a parameter, using `new NpgsqlParameter<T>(name, value)`. String interpolation is only for compile-time constants: enum values cast to `int`, `const` strings, and table or constraint names exposed by entity configurations.

For an optional filter, interpolate the fragment conditionally and add its parameter under the same condition. For `LIKE`, put the wildcards in the parameter value, not in the SQL.

```csharp
// write
var sql = $"""
    select id, first_name, last_name from users
    where tenant_id = @tenantId
    {(hasQuery ? "and last_name like @query" : "")}
    and created_by_event = {(int)UserEvent.Invited}
    """;
await using var cmd = ds.CreateCommand(sql);
cmd.Parameters.Add(new NpgsqlParameter<int>("tenantId", tenantId));
if (hasQuery) cmd.Parameters.Add(new NpgsqlParameter<string>("query", $"%{query}%"));

// not
var sql = $"select ... where tenant_id = {tenantId} and last_name like '%{query}%'";
```

Why: parameters rule out injection and let Postgres reuse the plan. The generic `NpgsqlParameter<T>` takes the database type from `T` and avoids boxing.
