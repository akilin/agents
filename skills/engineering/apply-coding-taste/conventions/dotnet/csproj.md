# .csproj and .props conventions

- Put shared compiler settings such as nullable, implicit usings, language version and warning policy in `Directory.Build.props`.
- Use `$(RepoRoot)` for project references: `<ProjectReference Include="$(RepoRoot)\src\api\Api.csproj" />`
