#!/usr/bin/env bash
# Test command for coding agents: no output on success, only the failures on failure. Lives at the repo root.
# Only routes a target to a script in scripts/. Holds the targets and the paths of this repo.
# Written by the setup-akilin-skills skill, which keeps the targets when it runs again. The scripts come from the sync-configs skill.

cd "$(dirname "$0")" || exit 1

case ${1:-} in
	unit) exec scripts/dotnet-test.sh tests/unit-tests/UnitTests.csproj "${@:2}" ;;
	integration) exec scripts/dotnet-test.sh tests/integration/IntegrationTests.csproj "${@:2}" ;;
	spa) exec scripts/spa-test.sh src/spa "${@:2}" ;;
	e2e)
		# playwright.config.ts reads it too
		export BASE_URL=${BASE_URL:-http://localhost:3000}
		exec scripts/playwright-test.sh src/spa "$BASE_URL/api/" "${@:2}"
		;;
esac

echo 'usage: ./test.sh unit|integration [filter]' >&2
echo '       ./test.sh spa|e2e [file filter] [test name]' >&2
exit 2
