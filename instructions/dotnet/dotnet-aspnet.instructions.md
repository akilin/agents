---
description: Conventions for ASP.NET API endpoints.
applyTo: '**/*.cs'
---
### ASP.NET
- Endpoints accept and return DTOs. Never expose domain entities in request or response bodies. This keeps the API contract independent of the persistence model and avoids leaking internal columns.
- Prefer `record` types for DTOs.
