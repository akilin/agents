---
applyTo: '**/*.cs'
---
### C#
- Prefer `NodaTime` types for dates and times. It's ok to use BCL types when a library takes them. Don't build a NodaTime value only to convert it at the call site.
