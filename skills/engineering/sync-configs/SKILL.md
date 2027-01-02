---
name: sync-configs
description: "Bring the shared configs, such as .editorconfig and format.sh, into this repo or update them, and keep the local edits of the repo."
disable-model-invocation: true
---

# Sync Configs

[sync-configs.sh](./sync-configs.sh) merges the shared configs in [templates/](./templates/) into the repo of the current directory. The repo edits its copies directly, for example to add or to remove a rule, and an update keeps these edits. `.sync-configs` in the repo root lists the synced configs. Commit it.

Run the script with `bash <folder of this skill>/sync-configs.sh`. Its header lists the options.

## Sync

1. Start with a clean working tree. If there are uncommitted changes other than those of `apm install` or `apm update`, ask the user what to do with them.
2. Run the script:
   - **The repo has a `.sync-configs`**: run it without arguments. It updates each config in the list and adds no other.
   - **The repo has none, or the user wants another config**: run it with the paths of the configs that the user named. If the user named none, list the templates and ask. A path is relative to the repo root, and its file name selects the template.
   - **The script stops because the repo already has the config**: run the `--adopt` command that it prints. It keeps the file of the repo and prints the differences: `-` lines are only in the template, `+` lines only in the repo. Ask the user which `-` lines to take over, and edit the file. Every difference that stays is a local edit from then on. If the first command also named other configs, run it again: it changed nothing.
3. If the script added `Linting.props`, follow [First copy of `Linting.props`](#first-copy-of-lintingprops).
4. If the script added, updated or adopted `oxlint.config.ts`, and the repo does not use `@akilin/api-kit`, follow [Repo without api-kit](#repo-without-api-kit).
5. If the script added `oxlint.config.ts` or `oxfmt.config.ts`, follow [First copy of the frontend configs](#first-copy-of-the-frontend-configs). If it updated or adopted one of them, do only steps 1 and 2 of that section: a new version can need another package or setting.
6. If the script added, updated or adopted a `*.sh` file, follow [Synced scripts](#synced-scripts).
7. Review `git diff`, and commit the synced files with `.sync-configs` and the changes of `apm install` or `apm update`.
8. If the repo has a `format.sh`, run it. It checks the whole repo, so a new rule can also report old code. If it changes files or reports findings, report both counts and ask the user whether to do the cleanup now.
   - **Yes**: commit the cleanup separately from the sync. Otherwise, the next style pass adds it to a feature branch.
   - **No**: revert the changes of `format.sh`.

## First copy of `Linting.props`

`Linting.props` does nothing until the repo imports it. Without the import, the build and `--check` still pass.

1. Sync `BannedSymbols.txt` and `BannedSymbols.Deferred.txt` too. `Linting.props` reads them from its own folder, and a build with every rule on fails if one is missing. If the repo already had a `BannedSymbols.txt`, remove from it each ban that `BannedSymbols.Deferred.txt` also has. A ban in both files stays upfront, and a build with every rule on fails with RS0031.
2. Import it at the top of `Directory.Build.props`: `<Import Project="$(MSBuildThisFileDirectory)Linting.props" />`.
3. Remove the old lint part from `Directory.Build.props`: each property and item that `Linting.props` also sets. A property that stays below the import overrides the shared value.
4. Add the version of `Microsoft.CodeAnalysis.BannedApiAnalyzers` to `Directory.Packages.props`.
5. If a Dockerfile copies `Directory.Build.props`, copy `Linting.props` with it, before the restore. Copy both `BannedSymbols` files before the build.
6. Prove the import with one deliberate violation: add `Thread.Sleep(1);` to a method and build. The build must fail with RS0030. Remove the violation, and don't commit it.

## First copy of the frontend configs

`oxlint.config.ts` and `oxfmt.config.ts` go in the frontend folder, next to its `package.json`.

1. Install the missing packages that they need as dev dependencies: `oxlint`, `oxlint-plugin-eslint` and `oxlint-tsgolint` for the first one, `oxfmt` and `oxc-config-mantine` for the second one. Without `oxlint-tsgolint`, oxlint stops with an error and checks nothing.
2. If the script added, updated or adopted `oxlint.config.ts`, remove `noUnusedLocals` and `noUnusedParameters` from each `tsconfig*.json` of the frontend. oxlint reports unused code, but as a deferred rule. With these settings, `tsc` would still stop the implementer.
3. If the repo has an `.oxlintrc.json` or `.oxfmtrc.json`, ask the user which of its settings to take over, add them to the new file, and delete the old one.
4. Add both files to the `include` of the `tsconfig*.json` that covers `vite.config.ts`, and run `tsc -b`. `oxlint.config.ts` reads `process.env`. If `tsc -b` reports TS2591 for it, install `@types/node`.
5. Some rules name code that the repo can lack, such as `useAppForm` or `translations.ts`. Ask the user whether to remove these rules or to add that code.

## Repo without api-kit

`oxlint.config.ts` imports the lint rules of `@akilin/api-kit`. Without the package, the import fails and oxlint checks nothing. Delete these lines. They are local edits, so a later update keeps them deleted.

- the import from `@akilin/api-kit/oxlint`
- the constants `isActive`, `apiKitImports` and `apiKitSyntax`
- `...apiKitImports` and `...apiKitSyntax` in the rules, but not the other entries on the same line
- the override for `src/api/api.ts`

If the import fails in a repo that uses the package, update the package.

## Synced scripts

For each synced `*.sh` file:

1. Make it executable: `chmod +x <path>`, or `git add --chmod=+x <path>` where the filesystem doesn't keep the bit.
2. Make sure that `.gitattributes` gives shell scripts LF line endings. Add `*.sh text eol=lf` if it is missing.

The test scripts go in `scripts/`: `dotnet-test.sh`, `spa-test.sh` and `playwright-test.sh`. The `test.sh` in the repo root calls them there, with the paths of the repo. `setup-akilin-skills` writes `test.sh` and adds the scripts that the repo needs. If the repo has no such `test.sh`, tell the user to run `/setup-akilin-skills`. A full run of `spa-test.sh` needs `oxlint`, `oxlint-tsgolint` and `typescript` in the frontend. If one is missing, offer to install it.

For `format.sh`, also look at the repo and set the settings at the top of the script. They are local edits, so a later update keeps them.

- `has_dotnet`: `true` if the repo has a `.csproj` file, else `false`. The .NET tools need exactly one `*.sln` or `*.slnx` in the repo root. If a .NET repo has none, or more than one, ask the user what to do.
- `spa_folder`: the folder of the frontend, relative to the repo root. It is the folder whose `package.json` has `oxlint` and `oxfmt`. Leave it empty if the repo has no frontend. If a frontend lacks one of these tools, offer to sync `oxlint.config.ts` and `oxfmt.config.ts` first.

The .NET tools enforce the rules of `.editorconfig`. If a .NET repo has no `.editorconfig`, offer to sync it too. Without it, `format.sh` enforces only the defaults of the SDK. If the repo keeps an `.editorconfig` of its own, tell the user that an option without a severity, such as `csharp_style_var_when_type_is_apparent = true`, is enforced only after it gets one.

Don't mention `format.sh` in `AGENTS.md` or `CLAUDE.md`. The implementer would then run it and get the findings of the deferred rules. The style pass of `apply-coding-taste` runs it later.

## Resolve a conflict

On a conflict, the script writes conflict markers into the file, records nothing for it and stops. The markers show three versions: `repo`, `last synced template` and `new template`.

1. Compare `last synced template` with each of the other two, to see what each side changed. Keep the intent of both changes. If they contradict each other, ask the user.
2. Remove the markers, and run the `--adopt` command that the script printed. It records the new template.
3. Run the script again without arguments. It stopped at the first conflict, so other configs can still have an update. Then continue with step 3 of [Sync](#sync).

If the script cannot find the last synced template, there is no base for a merge. First read the `curl` error above the message. With error 403, GitHub blocks more downloads for up to an hour (60 calls per hour without a login), so try again later. With error 404, the template was never pushed: run the script with `--adopt` and the path, and take over the changes from the differences that it prints.

## Edit a config in this repo

- Edit the file directly.
- Add a ban of this repo to the "Local" section at the top of a `BannedSymbols` file, with an empty line before and after it. Related bans form a group without empty lines between them.
- To remove a ban, delete only its line and keep the empty lines around it. Then only an update that changes a line directly next to the removed one, or adds a ban there, causes a conflict.
- To stop the sync of a config, delete its line from `.sync-configs`. If you delete only the file, the next update adds it again.
- `--check` fails if an installed template is not the last synced one, or if a synced config is missing. It allows local edits. `--check --strict` also fails on a local edit.

## Leave out an upfront rule

List the wanted rules in `apm.yml`, not the whole pack.

## Change a shared config for every repo

1. Try the edit in `demo-app`. Until the last step, `--check --strict` fails there.
2. Copy the file to `skills/engineering/sync-configs/templates/` in the `agents` repo, and push it.
3. Run `apm update` in `demo-app`, then sync.
