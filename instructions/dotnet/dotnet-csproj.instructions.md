---
description: Use when editing .csproj or .props files
applyTo: '**/*.{csproj,props}'
---
### .csproj and .props

- Put shared compiler settings such as nullable, implicit usings, language version and warning policy in `Directory.Build.props`.
- Use `$(RepoRoot)` for project references: `<ProjectReference Include="$(RepoRoot)\src\api\Api.csproj" />`
