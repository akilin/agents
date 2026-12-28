#!/usr/bin/env bash
# Runs the Playwright tests of a frontend for coding agents: no output on success, only the failures on failure.
# Usage: scripts/playwright-test.sh <frontend folder> <app URL> [file filter] [test name], from the repo root. test.sh in the repo root calls it.
# The app must run already. An error status below 500 is ok, so the URL can need a login.
# Comes from the sync-configs skill.

set -u

if [[ $# -lt 2 || $# -gt 4 ]]; then
	printf 'usage: %s <frontend folder> <app URL> [file filter] [test name]\n' "${0##*/}" >&2
	exit 2
fi

app_status=$(curl -sk --max-time 10 -o /dev/null -w '%{http_code}' "$2")
if [[ $app_status != [1-4]* ]]; then
	printf 'the app does not run: HTTP status %s from %s\n' "$app_status" "$2" >&2
	exit 1
fi

cd "$1" || exit 1

output=$(mktemp)
trap 'rm -f "$output"' EXIT

filter_args=()
if [[ -n ${3:-} ]]; then
	filter_args+=("$3")
fi
if [[ -n ${4:-} ]]; then
	# Playwright reads the name as a regular expression
	filter_args+=(--grep "$(sed 's/[][\.*^$+?(){}|]/\\&/g' <<<"$4")")
fi

pnpm exec playwright test --reporter=list --quiet "${filter_args[@]}" >"$output" 2>&1
status=$?

if [[ $status -eq 0 ]]; then
	exit 0
fi

# after a syntax error, Playwright prints this message too, below the error
if grep -m 1 . "$output" | grep -q 'Error: No tests found'; then
	if [[ $# -gt 2 ]]; then
		printf 'no tests matched: %s\n' "${*:3}" >&2
	else
		printf 'no tests found\n' >&2
	fi
	exit 1
fi

folder=$1 perl -0pe '
	s/\e\[[0-9;]*[A-Za-z]//g;
	s/^Running \d+ tests? using .*\n|^  (✓|✘|-) .*\n//mg;
	s/^ +attachment #\d+: trace .*?show-trace.*?\n\n//msg;
	s/ *(─)+//g;
	s/^( +Error Context: )/$1$ENV{folder}\//mg;
	s/\A\n+//;
	s/\n( *\n){2,}/\n\n/g;
' "$output" >&2

exit "$status"
