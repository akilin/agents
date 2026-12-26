#!/usr/bin/env bash
# Tests skills/engineering/sync-configs/sync-configs.sh in temporary git repos. Needs network access.
# Usage: bash scripts/test-sync-configs.sh [test name]
set -uo pipefail
cd "$(dirname "$0")/.."

script=$PWD/skills/engineering/sync-configs/sync-configs.sh

fail() { echo "  $*" >&2; exit 1; }

sync() { bash "$skill/sync-configs.sh" "$@" > "$work/output" 2>&1; }

sync_ok() { sync "$@" || fail "'sync $*' failed: $(cat "$work/output")"; }

sync_fails() { ! sync "$@" || fail "'sync $*' passed: $(cat "$work/output")"; }

write_template() { printf '%s\n' "${@:2}" > "$skill/templates/$1"; }

write_config() { printf '%s\n' "${@:2}" > "$1"; }

commit() { git add -A && git commit -qm "$1"; }

expect_config() {
  local actual expected
  actual=$(cat "$1")
  expected=$(printf '%s\n' "${@:2}")
  [[ $actual == "$expected" ]] || fail "$1 is:"$'\n'"$actual"$'\n'"expected:"$'\n'"$expected"
}

expect_output() { grep -qF -- "$1" "$work/output" || fail "the output has no '$1': $(cat "$work/output")"; }

test_first_copy_adds_only_the_named_config() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'

  sync_ok .editorconfig

  expect_config .editorconfig 'indent = 4'
  [[ ! -e BannedSymbols.txt ]] || fail 'the script added a config that the user did not name'
  expect_config .sync-configs "$(git hash-object .editorconfig) .editorconfig"
}

test_a_config_goes_to_the_named_folder_of_the_repo_root() {
  write_template oxlint.config.ts 'rules'
  mkdir -p docs
  cd docs || exit 1

  sync_ok src/spa/oxlint.config.ts

  expect_config ../src/spa/oxlint.config.ts 'rules'
}

test_update_replaces_a_config_without_local_edits() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'
  sync_ok .editorconfig
  commit 'first sync'
  write_template .editorconfig 'indent = 2'

  sync_ok

  expect_config .editorconfig 'indent = 2'
  expect_config .sync-configs "$(git hash-object .editorconfig) .editorconfig"
  [[ ! -e BannedSymbols.txt ]] || fail 'the update added a config'
}

test_update_keeps_an_added_rule_and_a_removed_rule() {
  write_template .editorconfig 'root = true' '' 'indent = 4' '' 'var = false' '' 'braces = false' '' 'eol = lf'
  sync_ok .editorconfig
  write_config .editorconfig 'root = true' '' 'indent = 4' '' 'braces = false' '' 'eol = lf' '' 'local = true'
  commit 'local edits'
  write_template .editorconfig 'root = true' '' 'indent = 2' '' 'var = false' '' 'braces = false' '' 'eol = lf'

  sync_ok

  expect_config .editorconfig 'root = true' '' 'indent = 2' '' 'braces = false' '' 'eol = lf' '' 'local = true'
}

test_update_keeps_a_removed_ban_next_to_a_new_ban() {
  write_template BannedSymbols.txt 'ban clocks' '' 'ban sleep' '' 'ban console'
  sync_ok BannedSymbols.txt
  write_config BannedSymbols.txt 'ban clocks' '' '' 'ban console'
  commit 'remove a ban'
  write_template BannedSymbols.txt 'ban clocks' '' 'ban sleep' '' 'ban newtonsoft' '' 'ban console'

  sync_ok

  expect_config BannedSymbols.txt 'ban clocks' '' '' 'ban newtonsoft' '' 'ban console'
}

test_existing_config_without_a_recorded_hash_changes_nothing() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'
  write_config .editorconfig 'indent = 8'
  mkdir 'my app'
  write_config 'my app/.editorconfig' 'indent = 3'

  sync_fails BannedSymbols.txt .editorconfig 'my app/.editorconfig'

  expect_output "bash $skill/sync-configs.sh --adopt .editorconfig my\\ app/.editorconfig"
  expect_config .editorconfig 'indent = 8'
  [[ ! -e BannedSymbols.txt && ! -e .sync-configs ]] || fail 'the script changed the repo'
}

test_adopt_keeps_the_config_and_later_updates_merge() {
  write_template .editorconfig 'root = true' '' 'indent = 4' '' 'eol = lf'
  write_config .editorconfig 'root = true' '' 'indent = 4' '' 'eol = crlf'

  sync_ok --adopt .editorconfig

  expect_config .editorconfig 'root = true' '' 'indent = 4' '' 'eol = crlf'
  expect_output '-eol = lf'
  expect_output '+eol = crlf'
  commit 'adopt'
  write_template .editorconfig 'root = false' '' 'indent = 4' '' 'eol = lf'

  sync_ok

  expect_config .editorconfig 'root = false' '' 'indent = 4' '' 'eol = crlf'
}

test_update_without_a_new_template_does_not_need_the_old_one() {
  write_template .editorconfig 'indent = 4'
  sync_ok .editorconfig
  write_config .editorconfig 'indent = 8'

  sync_ok

  expect_config .editorconfig 'indent = 8'
}

test_config_with_crlf_merges_and_keeps_crlf() {
  write_template .editorconfig 'root = true' '' 'indent = 4' '' 'eol = lf'
  sync_ok .editorconfig
  printf 'root = true\r\n\r\nindent = 4\r\n\r\neol = lf\r\n\r\nlocal = true\r\n' > .editorconfig
  sed -i $'s/$/\r/' .sync-configs
  commit 'crlf'
  write_template .editorconfig 'root = true' '' 'indent = 2' '' 'eol = lf'

  sync_ok

  printf 'root = true\r\n\r\nindent = 2\r\n\r\neol = lf\r\n\r\nlocal = true\r\n' | cmp - .editorconfig ||
    fail "the config is: $(cat -A .editorconfig)"
}

test_adopt_of_a_config_with_crlf_shows_only_the_local_edits() {
  write_template .editorconfig 'root = true' 'indent = 4'
  printf 'root = true\r\nindent = 8\r\n' > .editorconfig

  sync_ok --adopt .editorconfig

  expect_output '+indent = 8'
  ! grep -q '+root = true' "$work/output" || fail "the output has an equal line: $(cat "$work/output")"
}

test_conflict_stops_until_the_resolved_config_is_adopted() {
  write_template .editorconfig 'root = true' '' 'indent = 4'
  sync_ok .editorconfig
  write_config .editorconfig 'root = true' '' 'indent = 8'
  commit 'local edit'
  local old_hash
  old_hash=$(cat .sync-configs)
  write_template .editorconfig 'root = true' '' 'indent = 2'

  sync_fails

  expect_output 'conflict in .editorconfig'
  expect_output "bash $skill/sync-configs.sh --adopt .editorconfig"
  grep -q 'indent = 8' .editorconfig && grep -q 'indent = 2' .editorconfig ||
    fail "the config does not show both sides: $(cat .editorconfig)"
  expect_config .sync-configs "$old_hash"

  write_config .editorconfig 'root = true' '' 'indent = 3'
  sync_ok --adopt .editorconfig
  commit 'resolve'
  write_template .editorconfig 'root = false' '' 'indent = 2'
  sync_ok

  expect_config .editorconfig 'root = false' '' 'indent = 3'
}

test_unresolved_conflict_blocks_adopt_and_update() {
  write_template .editorconfig 'root = true' '' 'indent = 4'
  sync_ok .editorconfig
  write_config .editorconfig 'root = true' '' 'indent = 8'
  commit 'local edit'
  write_template .editorconfig 'root = true' '' 'indent = 2'
  sync_fails
  local conflicted
  conflicted=$(cat .editorconfig)

  sync_fails --adopt .editorconfig
  expect_output '.editorconfig still has conflict markers'
  sync_fails
  expect_output '.editorconfig still has conflict markers'
  expect_config .editorconfig "$conflicted"
}

test_old_template_comes_from_the_public_repo_when_local_git_does_not_have_it() {
  local licence_blob=dc8d9046a7260f64bf1588f0151e622f39f017fe
  ! git cat-file -e "$licence_blob" 2>/dev/null || fail 'local git has the blob'
  git -C "${script%/*}" cat-file blob "$licence_blob" > LICENCE
  echo "$licence_blob LICENCE" > .sync-configs
  sed 's/^MIT License$/MIT Licence/' LICENCE > "$skill/templates/LICENCE"
  echo 'local line' >> LICENCE

  sync_ok

  expect_config LICENCE "$(cat "$skill/templates/LICENCE")" 'local line'
}

test_old_template_in_neither_place_stops_and_changes_nothing() {
  write_template .editorconfig 'indent = 2'
  write_config .editorconfig 'indent = 4'
  local unknown_hash=1234567890123456789012345678901234567890
  write_config .sync-configs "$unknown_hash .editorconfig"

  sync_fails

  expect_output 'cannot find the old template of .editorconfig'
  expect_output "$unknown_hash"
  expect_config .editorconfig 'indent = 4'
  expect_config .sync-configs "$unknown_hash .editorconfig"
}

test_check_fails_only_when_the_installed_template_changed() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'
  sync_ok .editorconfig BannedSymbols.txt
  write_config .editorconfig 'indent = 8'
  commit 'local edit'

  sync_ok --check

  write_template .editorconfig 'indent = 2'
  write_template BannedSymbols.txt 'ban sleep'
  sync_fails --check
  expect_output '.editorconfig is not in sync'
  expect_output 'BannedSymbols.txt is not in sync'
  expect_config .editorconfig 'indent = 8'
}

test_strict_check_also_fails_on_a_local_edit() {
  write_template .editorconfig 'root = true' 'indent = 4'
  sync_ok .editorconfig
  sed -i $'s/$/\r/' .editorconfig
  sync_ok --check --strict

  write_config .editorconfig 'root = true' 'indent = 8'

  sync_fails --check --strict
  expect_output '.editorconfig has local edits'
}

test_check_fails_when_a_synced_config_is_missing() {
  write_template .editorconfig 'indent = 4'
  sync_ok .editorconfig
  rm .editorconfig

  sync_fails --check
  expect_output '.editorconfig is missing'
}

test_template_with_crlf_syncs_like_one_with_lf() {
  printf 'indent = 4\r\n' > "$skill/templates/.editorconfig"

  sync_ok .editorconfig

  printf 'indent = 4\n' | cmp - .editorconfig || fail "the config is: $(cat -A .editorconfig)"
  expect_config .sync-configs "$(printf 'indent = 4\n' | git hash-object --stdin) .editorconfig"
}

test_unknown_config_changes_nothing_and_lists_the_templates() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'

  sync_fails .editorconfig unknown.json

  expect_output 'no template for unknown.json'
  expect_output '.editorconfig'
  expect_output 'BannedSymbols.txt'
  [[ ! -e .editorconfig && ! -e .sync-configs ]] || fail 'the script changed the repo'
}

test_run_without_any_synced_config_asks_for_a_name() {
  write_template .editorconfig 'indent = 4'

  sync_fails
  expect_output 'Name the configs'
  sync_fails --check
  expect_output 'Name the configs'
}

test_adopt_needs_named_configs_that_exist() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'
  sync_ok .editorconfig

  sync_fails --adopt
  expect_output 'Name the configs'
  sync_fails --adopt BannedSymbols.txt
  expect_output 'BannedSymbols.txt does not exist'
}

test_unknown_option_changes_nothing() {
  write_template .editorconfig 'indent = 4'

  sync_fails --adpot .editorconfig

  expect_output 'unknown option --adpot'
  [[ ! -e .editorconfig ]] || fail 'the script changed the repo'
}

test_run_outside_a_git_repo_changes_nothing() {
  write_template .editorconfig 'indent = 4'
  cd "$work" || exit 1

  sync_fails .editorconfig

  [[ ! -e .editorconfig ]] || fail 'the script added a config outside a git repo'
}

run_test() (
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=Alice GIT_AUTHOR_EMAIL=alice@example.com \
    GIT_COMMITTER_NAME=Alice GIT_COMMITTER_EMAIL=alice@example.com
  mkdir "$work/repo"
  cd "$work/repo" || exit 1
  git init -q
  skill=$work/repo/.claude/skills/sync-configs
  mkdir -p "$skill/templates"
  cp "$script" "$skill/"
  "$1"
)

failures=0
count=0
for name in $(compgen -A function test_); do
  [[ -z ${1:-} || $name == "$1" ]] || continue
  count=$((count + 1))
  run_test "$name" || { echo "FAILED $name" >&2; failures=$((failures + 1)); }
done

((count > 0)) || { echo "no test matches '$1'" >&2; exit 1; }
((failures == 0)) || { echo "$failures of $count tests failed" >&2; exit 1; }
echo "sync-configs ok: $count tests"
