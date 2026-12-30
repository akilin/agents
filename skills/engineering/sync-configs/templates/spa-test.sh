#!/usr/bin/env bash
# Runs the Vitest tests of a frontend for coding agents: no output on success, only the failures on failure.
# A run without a filter also runs oxlint and the type check, but only if the tests pass, so that they never hide a failing test.
# test.sh in the repo root calls it, with the repo root as the current directory.
# Comes from the sync-configs skill.

set -u

if [[ $# -lt 1 || $# -gt 3 ]]; then
	printf 'usage: %s <frontend folder> [file filter] [test name]\n' "${0##*/}" >&2
	exit 2
fi

frontend_folder=$1
file_filter=${2:-}
test_name=${3:-}

cd "$frontend_folder" || exit 1

filter_args=()
if [[ -n $file_filter ]]; then
	filter_args+=("${file_filter#"$frontend_folder"/}")
fi
if [[ -n $test_name ]]; then
	# Vitest reads the name as a regular expression
	filter_args+=(--testNamePattern "$(sed 's/[][\.*^$+?(){}|]/\\&/g' <<<"$test_name")")
fi

output=$(mktemp)
trap 'rm -f "$output"' EXIT

# no limit here, because the dump is cut after the noise is out
DEBUG_PRINT_LIMIT=1000000 pnpm exec vitest run --reporter=agent "${filter_args[@]}" >"$output" 2>&1
status=$?

sed -i $'s/\x1B\\[[0-9;]*m//g' "$output"

# Vitest exits with 0 if no test has the name, or if all are skipped
no_test_ran() {
	grep -q '^No test files found' "$output" && return
	[[ $status -eq 0 ]] && ! grep -qE '^ +Tests .*[0-9]+ passed' "$output"
}

if no_test_ran; then
	if [[ $# -gt 1 ]]; then
		printf 'no tests matched, or all are skipped: %s\n' "${*:2}" >&2
	else
		printf 'no tests found\n' >&2
	fi
	exit 1
fi

if [[ $status -eq 0 ]]; then
	if [[ ${#filter_args[@]} -eq 0 ]]; then
		pnpm exec oxlint --deny-warnings --format=agent >&2 || status=1
		pnpm exec tsc -b --pretty false >&2 || status=1
	fi
	exit "$status"
fi

perl -0pe '
	s/^\s*RUN .*\n|^ +(Test Files|Start at|Duration) .*\n|^(⎯)+(\[.*\]⎯)?\n//mg;
	s/^ ❯ .*@testing-library\/.*\n//mg;

	# the HTML dump of Testing Library: without layout, and with the styles that hide an element from a query
	s/\n +(class|id|for|data-(?!testid)[\w-]+|style)="(?:(?!display: ?none|visibility: ?hidden)[^"])*"//g;
	s/"data:[^"]{100,}"/"data:..."/g;
	s/(<[\w-]+)\n +(\/?>)/$1$2/g;
	s/\n( +)<svg\b(?:(?!aria-label|<title).)*?\n\1<\/svg>//gs;
	s/\n +<(div|span) ?\/>//g;
	1 while s/\n( +)<(div|span)>((?:\n\1 .*)*)\n\1<\/\2>/$3/g;
	# findBy* prints the same dump two times
	s/(\nIgnored nodes: .*?)\n\1(?=\n)/$1/gs;
	s/\n  -{10,}\n//g;
	# long enough for a whole form or dialog
	my $max_length = 4000;
	s/(\nHere are the accessible roles:(?:(?!\nIgnored nodes: ).){$max_length}).*?(?=\nIgnored nodes: )/$1...\n/gs;
	s/(\nIgnored nodes: (?:(?!\n\n|\n ❯).){$max_length}).*?(?=\n\n|\n ❯)/$1.../gs;

	s/\A\n+//;
	s/\n{3,}/\n\n/g;
' "$output" >&2

exit "$status"
