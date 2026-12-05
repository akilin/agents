# EF Core practices

## Raw SQL

### Complex SQL: a chain of CTEs, each named in snake_case after the rows it holds

Break a complex query into a `WITH` chain. Each CTE does one step, and its name says which rows it holds, not its role in the query. The final `SELECT` has minimal logic and mostly combines named sets.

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
select c.id, c.name from customers c
where c.id in (
    select customer_id from orders
    where created_at > now() - interval '30 days'
    group by customer_id having sum(total) > @spendingLimit
)
```

Why: easier to read one at a time, instead of having to parse entire query at once. Easier to debug, as you can easily isolate and run only parts of it. The names say what each step yields without reading its body, and snake_case matches the surrounding table and column names.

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
