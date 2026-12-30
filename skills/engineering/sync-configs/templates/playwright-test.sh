#!/usr/bin/env bash
# Runs the Playwright tests of a frontend for coding agents: no output on success, only the failures on failure.
# test.sh in the repo root calls it, with the repo root as the current directory.
# The app must run already. An error status below 500 is ok, so the URL can need a login.
# Comes from the sync-configs skill.

set -u

if [[ $# -lt 2 || $# -gt 4 ]]; then
	printf 'usage: %s <frontend folder> <app URL> [file filter] [test name]\n' "${0##*/}" >&2
	exit 2
fi

frontend_folder=$1
app_url=$2
file_filter=${3:-}
test_name=${4:-}

# -k: a local app can have a self-signed certificate
app_status=$(curl -sk --max-time 10 -o /dev/null -w '%{http_code}' "$app_url")
if [[ $app_status != [1-4]* ]]; then
	printf 'the app does not run: HTTP status %s from %s\n' "$app_status" "$app_url" >&2
	exit 1
fi

cd "$frontend_folder" || exit 1

output=$(mktemp)
trap 'rm -f "$output"' EXIT

# Playwright reads both filters as regular expressions
escape_regex() { sed 's/[][\.*^$+?(){}|]/\\&/g' <<<"$1"; }

filter_args=()
if [[ -n $file_filter ]]; then
	filter_args+=("$(escape_regex "$file_filter")")
fi
if [[ -n $test_name ]]; then
	# the failures show "group › test", but Playwright matches "group test"
	filter_args+=(--grep "$(escape_regex "${test_name// › / }")")
fi

# Playwright also prints the logs of passing tests, so a full run hides all logs. A filtered run keeps them for debugging.
log_args=()
if [[ ${#filter_args[@]} -eq 0 ]]; then
	log_args=(--quiet)
fi

pnpm exec playwright test --reporter=list "${log_args[@]}" "${filter_args[@]}" >"$output" 2>&1
status=$?

no_test_ran() {
	# after a syntax error, Playwright prints this message too, below the error
	grep -m 1 . "$output" | grep -q 'Error: No tests found' && return
	# Playwright exits with 0 if all tests are skipped
	[[ $status -eq 0 ]] && ! grep -qE '[0-9]+ passed' "$output"
}

if no_test_ran; then
	if [[ $# -gt 2 ]]; then
		printf 'no tests matched, or all are skipped: %s\n' "${*:3}" >&2
	else
		printf 'no tests found\n' >&2
	fi
	exit 1
fi

if [[ $status -eq 0 ]]; then
	exit 0
fi

folder=$frontend_folder perl -0pe '
	s/\e\[[0-9;]*[A-Za-z]//g;
	s/^Running \d+ tests? using .*\n|^  (✓|✘|-) .*\n//mg;
	s/^ +attachment #\d+: trace .*?show-trace.*?\n\n//msg;
	s/ *(─)+//g;
	s/^( +Error Context: )/$1$ENV{folder}\//mg;
	s/\A\n+//;
	s/\n( *\n){2,}/\n\n/g;
' "$output" >&2

exit "$status"
