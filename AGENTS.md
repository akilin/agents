# Verifying work

After adding, renaming or moving anything under `skills/`, `instructions/` or `packs/`, run `bash scripts/check-names.sh`. It must exit 0.

After a change to `skills/engineering/sync-configs/sync-configs.sh`, run `bash scripts/test-sync-configs.sh`. It must exit 0. It needs network access.

After a change to `format.sh`, `oxlint.config.ts` or `oxfmt.config.ts` in `skills/engineering/sync-configs/templates/`, run `bash scripts/test-format.sh`. It must exit 0. It needs the .NET SDK, pnpm and network access.

After a change to `skills/engineering/setup-akilin-skills/test.sh`, or to `oxlint.config.ts` or a `*-test.sh` file in `skills/engineering/sync-configs/templates/`, run `bash scripts/test-test-scripts.sh`. It must exit 0. It needs the .NET SDK, pnpm and network access.

# Placing rules

Before you add or move a coding rule, read [docs/rule-placement.md](docs/rule-placement.md).

Use the terms of `GLOSSARY.md` when you write about rules and passes.

# Keeping the README current

`README.md` is the consumer-facing catalog. Update it in the same change whenever you add, remove, rename or move a skill, instruction or pack. Also update it when you change something it describes: a skill's purpose, an instruction's `applyTo` glob, a pack's contents or assumptions, or the install commands.

# Packs that mirror skill folders

`packs/general` includes every skill under `skills/general/`, and `packs/engineering` includes every skill under `skills/engineering/`. When you add, remove, rename or move a skill in one of those folders, update the matching pack's `apm.yml` in the same change so the pack keeps listing all of them.

# Instruction file headings

Start the body of every `*.instructions.md` file, right after the frontmatter, with a `###` heading naming its topic, e.g. `### EF Core`. Use `###`, not `##`: `apm compile` merges instruction files that share an `applyTo` glob into one `AGENTS.md` under a generated `## Files matching <glob>` heading, and the file's heading is the only thing that separates it from the others there.

# Latest versions only

Assume the latest version of every language, framework, library and tool, both in the content you write under `skills/` and `instructions/` and in the work you do in this repo. State only the current way to do something. Do not add backwards compatibility notes: no fallback for an older version, such as "if on an older version, use `api.foo()`", and no note on when a feature became available, such as "(C# 12+)".
