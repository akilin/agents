#!/usr/bin/env bash
# Tests skills/engineering/sync-configs/sync-configs.sh in temporary git repos. Needs network access.
# Usage: bash scripts/test-sync-configs.sh [test name]
set -uo pipefail
cd "$(dirname "$0")/.."

script=$PWD/skills/engineering/sync-configs/sync-configs.sh
indent_4_hash=4cda80adb6e74020f88cb6fcbe75cb43df8f2eeb
indent_2_hash=719789469630d3ebfc4eaaefb43a90e0b636a9fd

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

expect_no_file() { [[ ! -e $1 ]] || fail "the script added $1"; }

make_conflict() {
  write_template .editorconfig 'root = true' '' 'indent = 4'
  sync_ok .editorconfig
  write_config .editorconfig 'root = true' '' 'indent = 8'
  commit 'local edit'
  write_template .editorconfig 'root = true' '' 'indent = 2'
  sync_fails
}

test_first_copy_adds_only_the_named_config() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'

  sync_ok .editorconfig

  expect_config .editorconfig 'indent = 4'
  expect_no_file BannedSymbols.txt
  expect_config .sync-configs "$indent_4_hash .editorconfig"
}

test_a_config_goes_to_the_named_folder_of_the_repo_root() {
  write_template oxlint.config.ts 'rules'
  mkdir -p docs
  cd docs || exit 1
  skill=../.claude/skills/sync-configs

  sync_ok 'src/my spa/oxlint.config.ts'
  sync_ok --check

  expect_config '../src/my spa/oxlint.config.ts' 'rules'
  expect_config ../.sync-configs 'de7475d8888cd0da43c60eccee4040c767cd2a80 src/my spa/oxlint.config.ts'
}

test_script_in_another_repo_syncs_the_repo_of_the_current_directory() {
  write_template .editorconfig 'indent = 4'
  mkdir "$work/other-repo"
  cd "$work/other-repo" || exit 1
  git init -q

  sync_ok .editorconfig

  expect_config .editorconfig 'indent = 4'
  expect_no_file "$work/repo/.editorconfig"
}

test_path_that_is_not_relative_to_the_repo_root_changes_nothing() {
  write_template .editorconfig 'indent = 4'

  for path in ../.editorconfig ./.editorconfig docs/../.editorconfig "$PWD/.editorconfig"; do
    sync_fails "$path"
    expect_output "$path is not a path relative to the repo root"
  done

  expect_no_file .editorconfig
  expect_no_file ../.editorconfig
  expect_no_file .sync-configs
}

test_named_config_updates_without_the_other_synced_configs() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'
  sync_ok BannedSymbols.txt
  sync_ok .editorconfig
  commit 'first sync'
  write_template .editorconfig 'indent = 2'
  write_template BannedSymbols.txt 'ban sleep'

  sync_ok .editorconfig

  expect_config .editorconfig 'indent = 2'
  expect_config BannedSymbols.txt 'ban clocks'
  sync_ok --check .editorconfig
  sync_fails --check BannedSymbols.txt
  [[ $(cut -d ' ' -f 2 .sync-configs) == $'.editorconfig\nBannedSymbols.txt' ]] ||
    fail "the list is not sorted: $(cat .sync-configs)"
}

test_update_adds_a_deleted_config_that_is_still_in_the_list() {
  write_template .editorconfig 'indent = 4'
  sync_ok .editorconfig
  rm .editorconfig

  sync_ok

  expect_config .editorconfig 'indent = 4'
}

test_update_replaces_a_config_without_local_edits() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'
  sync_ok .editorconfig
  commit 'first sync'
  write_template .editorconfig 'indent = 2'

  sync_ok

  expect_config .editorconfig 'indent = 2'
  expect_config .sync-configs "$indent_2_hash .editorconfig"
  expect_no_file BannedSymbols.txt
}

test_update_keeps_an_added_rule_and_a_removed_rule() {
  write_template .editorconfig 'root = true' '' 'indent = 4' '' 'var = false' '' 'braces = false' '' 'eol = lf'
  sync_ok .editorconfig
  write_config .editorconfig 'root = true' '' 'indent = 4' '' 'braces = false' '' 'eol = lf' '' 'local = true'
  commit 'local edits'
  write_template .editorconfig 'root = true' '' 'indent = 2' '' 'var = false' '' 'braces = false' '' 'eol = lf'

  sync_ok

  expect_config .editorconfig 'root = true' '' 'indent = 2' '' 'braces = false' '' 'eol = lf' '' 'local = true'
  commit 'first update'
  write_template .editorconfig 'root = true' '' 'indent = 3' '' 'var = false' '' 'braces = false' '' 'eol = lf'

  sync_ok

  expect_config .editorconfig 'root = true' '' 'indent = 3' '' 'braces = false' '' 'eol = lf' '' 'local = true'
}

test_update_keeps_the_empty_lines_at_the_end() {
  write_template .editorconfig 'indent = 4' '' 'eol = lf' '' ''
  sync_ok .editorconfig
  commit 'first sync'
  write_template .editorconfig 'indent = 2' '' 'eol = lf' '' ''

  sync_ok

  cmp "$skill/templates/.editorconfig" .editorconfig || fail 'the config differs from the template'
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
  expect_no_file BannedSymbols.txt
  expect_no_file .sync-configs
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
  make_conflict

  expect_output 'conflict in .editorconfig'
  expect_output "bash $skill/sync-configs.sh --adopt .editorconfig"
  expect_config .editorconfig 'root = true' '' '<<<<<<< repo' 'indent = 8' '||||||| last synced template' 'indent = 4' \
    '=======' 'indent = 2' '>>>>>>> new template'
  sync_fails --check

  write_config .editorconfig 'root = true' '' 'indent = 3'
  sync_ok --adopt .editorconfig
  commit 'resolve'
  write_template .editorconfig 'root = false' '' 'indent = 2'
  sync_ok

  expect_config .editorconfig 'root = false' '' 'indent = 3'
}

test_unresolved_conflict_blocks_adopt_and_update() {
  make_conflict
  local conflicted
  conflicted=$(cat .editorconfig)

  sync_fails --adopt .editorconfig
  expect_output '.editorconfig still has conflict markers'
  sync_fails
  expect_output '.editorconfig still has conflict markers'
  expect_config .editorconfig "$conflicted"
}

test_conflict_keeps_the_records_of_the_configs_before_it() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'
  sync_ok .editorconfig BannedSymbols.txt
  write_config BannedSymbols.txt 'ban newtonsoft'
  commit 'local edit'
  write_template .editorconfig 'indent = 2'
  write_template BannedSymbols.txt 'ban sleep'

  sync_fails .editorconfig BannedSymbols.txt

  sync_ok --check .editorconfig
}

test_config_that_git_cannot_merge_stops_and_changes_nothing() {
  write_template .editorconfig 'indent = 4'
  sync_ok .editorconfig
  printf 'indent = 8\0\n' > .editorconfig
  commit 'binary'
  write_template .editorconfig 'indent = 2'

  sync_fails

  expect_output 'git cannot merge .editorconfig'
  printf 'indent = 8\0\n' | cmp - .editorconfig || fail 'the config changed'
  expect_config .sync-configs "$indent_4_hash .editorconfig"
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

  expect_output 'cannot find the last synced template of .editorconfig'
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
  sync_fails --check
}

test_strict_check_also_fails_on_a_local_edit() {
  write_template .editorconfig 'root = true' 'indent = 4'
  sync_ok .editorconfig
  sed -i $'s/$/\r/' .editorconfig
  sync_ok --check --strict

  write_config .editorconfig 'root = true' 'indent = 8'

  sync_fails --check --strict
  expect_output '.editorconfig has local edits'
  expect_config .editorconfig 'root = true' 'indent = 8'
}

test_check_fails_for_a_config_that_was_never_synced() {
  write_template .editorconfig 'indent = 4'
  write_config .editorconfig 'indent = 4'

  sync_fails --check .editorconfig

  expect_output '.editorconfig is not in sync'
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
  expect_config .sync-configs "$indent_4_hash .editorconfig"
}

test_unknown_config_changes_nothing_and_lists_the_templates() {
  write_template .editorconfig 'indent = 4'
  write_template BannedSymbols.txt 'ban clocks'

  sync_fails .editorconfig unknown.json

  expect_output 'no template for unknown.json'
  expect_output '.editorconfig'
  expect_output 'BannedSymbols.txt'
  expect_no_file .editorconfig
  expect_no_file .sync-configs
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
  rm .editorconfig
  sync_fails --adopt .editorconfig
  expect_output '.editorconfig does not exist'
}

test_unknown_option_changes_nothing() {
  write_template .editorconfig 'indent = 4'

  sync_fails --adpot .editorconfig

  expect_output 'unknown option --adpot'
  expect_no_file .editorconfig
}

test_options_that_do_not_belong_together_change_nothing() {
  write_template .editorconfig 'indent = 4'
  write_config .editorconfig 'indent = 8'

  sync_fails --check --adopt .editorconfig
  sync_fails --adopt --strict .editorconfig
  sync_fails --strict .editorconfig

  expect_output 'unknown option --strict'
  expect_no_file .sync-configs
}

test_run_outside_a_git_repo_changes_nothing() {
  write_template .editorconfig 'indent = 4'
  cd "$work" || exit 1

  sync_fails .editorconfig

  expect_no_file .editorconfig
}

run_test() (
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME="Alice Archer" GIT_AUTHOR_EMAIL=alice@example.com \
    GIT_COMMITTER_NAME="Alice Archer" GIT_COMMITTER_EMAIL=alice@example.com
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
