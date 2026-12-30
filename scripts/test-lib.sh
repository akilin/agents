# Shared by the test scripts in this folder. Each one defines run_test and functions named test_*, then calls run_tests.

# pnpm refuses a version that is less than one day old, and then installs an older api-kit without an error
add_packages() {
  printf "minimumReleaseAgeExclude:\n  - '@akilin/api-kit'\n" > pnpm-workspace.yaml
  pnpm add --silent "$@"
}

deferred_lint_violation="export const role = (level: number) => (level > 1 ? 'admin' : level > 0 ? 'owner' : 'guest');"

fail() { echo "  $*" >&2; exit 1; }

expect_output() { grep -qF -- "$1" "$work/output" || fail "the output has no '$1': $(cat "$work/output")"; }

run_tests() {
  local subject=$1 only=${2:-} failures=0 count=0 name
  for name in $(compgen -A function test_); do
    [[ -z $only || $name == "$only" ]] || continue
    count=$((count + 1))
    run_test "$name" || { echo "FAILED $name" >&2; failures=$((failures + 1)); }
  done

  ((count > 0)) || { echo "no test matches '$only'" >&2; exit 1; }
  ((failures == 0)) || { echo "$failures of $count tests failed" >&2; exit 1; }
  echo "$subject ok: $count tests"
}
