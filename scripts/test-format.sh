#!/usr/bin/env bash
# Tests skills/engineering/sync-configs/templates/format.sh with a fake dotnet.
# Usage: bash scripts/test-format.sh [test name]
set -uo pipefail
cd "$(dirname "$0")/.."

script=$PWD/skills/engineering/sync-configs/templates/format.sh

fail() { echo "  $*" >&2; exit 1; }

format() { PATH=$work/bin:$PATH ./format.sh > "$work/output" 2>&1; }

make_dotnet_command_fail() { echo "$1" >> "$work/failing"; }

expect_output() { grep -qF -- "$1" "$work/output" || fail "the output has no '$1': $(cat "$work/output")"; }

test_failing_dotnet_format_does_not_hide_the_findings_of_the_build() {
  make_dotnet_command_fail format
  make_dotnet_command_fail build

  ! format || fail 'format.sh passed'

  expect_output 'finding of dotnet format'
  expect_output 'finding of dotnet build'
}

test_one_failing_command_fails_the_run() {
  local command
  for command in format build; do
    echo "$command" > "$work/failing"
    ! format || fail "format.sh passed, but dotnet $command failed"
  done
}

test_run_without_findings_passes() {
  format || fail "format.sh failed: $(cat "$work/output")"

  expect_output 'ran dotnet format'
  expect_output 'ran dotnet build'
}

test_repo_without_dotnet_skips_the_dotnet_commands() {
  sed -i 's/^has_dotnet=true$/has_dotnet=false/' format.sh

  format || fail "format.sh failed: $(cat "$work/output")"

  ! grep -q 'ran dotnet' "$work/output" || fail "format.sh ran dotnet: $(cat "$work/output")"
}

run_test() (
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  mkdir "$work/bin" "$work/repo"
  touch "$work/failing"
  cat > "$work/bin/dotnet" <<FAKE
#!/usr/bin/env bash
echo "ran dotnet \$1"
if grep -qx "\$1" "$work/failing"; then echo "finding of dotnet \$1"; exit 1; fi
FAKE
  chmod +x "$work/bin/dotnet"
  cp "$script" "$work/repo/"
  cd "$work/repo" || exit 1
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
echo "format ok: $count tests"
