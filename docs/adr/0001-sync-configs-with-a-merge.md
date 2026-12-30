# Sync the shared configs with a three-way merge

This repo owns the shared configs, such as `.editorconfig`, next to the prose rules, so one commit can change both. APM installs them as templates in the `sync-configs` skill, and a script merges them into each repo. The script merges because a repo edits its configs directly, both to add and to remove rules, and an update must keep these edits.

A merge needs the last synced template as its base. A repo stores only the blob hash of that template, in `.sync-configs`. Git finds the content by this hash in the repo itself, if the repo commits its skills. Otherwise, the script downloads it from the public `agents` repo by the same hash, without a login. A stored copy of each template would be a second config file that people and tools can confuse with the real one.

## Considered Options

- **A plain copy**: each update deletes the local edits.
- **A marked block for local edits, or a separate local file**: it can add a rule, but it cannot remove one from the shared part.
- **NuGet and npm packages**: the configs need two package types and a release for each change, and the prose comes through APM. One commit could then no longer change a rule and its config together. Editors and `dotnet format` also need a real `.editorconfig` in the repo.
- **A merge by an agent**: it costs tokens for each update, and it can lose an edit with no error. An agent only resolves the conflicts that the script reports.
- **Copier**: it does the same merge, but each repo then needs Python and a second update tool next to APM, with its own version of the templates.
- **A merge without a base, for a repo that already has a config**: a test with two `.editorconfig` files put every line in conflict. The script stops instead, and `--adopt` records the current template as the base.

## Consequences

- A template must be on GitHub before a repo that does not commit its skills syncs it. Otherwise, the next update cannot find its base.
- `--check` compares with the installed templates, so a repo that does not commit its skills has no CI check.
- An edit next to a changed line causes a conflict, and a person or an agent must resolve it.
