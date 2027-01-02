#!/usr/bin/env bash
# Formatter for coding agents: formats .NET and frontend code, applies the fixes of the linters with every rule on,
# and prints what is left to fix by hand. Exit code 0 means nothing is left. Lives at the repo root, next to the solution.
# Comes from the sync-configs skill, which keeps the settings below when it updates the script.

set -e

has_dotnet=true

# empty if the repo has no frontend
spa_folder=src/spa

cd "$(dirname "$0")"

# Every tool runs, also after a failure, so that one tool does not hide the findings of another.
failed=0

if [[ $has_dotnet == true ]]; then
	# IDE0130 is excluded because dotnet format has no fix for it and crashes on it
	# (https://github.com/dotnet/format/issues/1623). The build still reports it. Drop the exclusion once that issue is fixed.
	# RunAnalyzersDuringBuild is the same switch as in the build below, as an environment variable because dotnet format has no -p.
	# Without it, dotnet format skips the CA rules where the repo's build removes them for agents.
	RunAnalyzersDuringBuild=true dotnet format --exclude-diagnostics IDE0130 -v q || failed=1

	# --no-incremental: an up-to-date project isn't recompiled, so its violations would go unreported.
	# The -p switches turn the rules on even where the repo's build turns them off for agents.
	# -warnaserror, not the TreatWarningsAsErrors property (turned off here even when the repo sets it): the property fails the compiler,
	# which keeps the projects depending on it from compiling, so only the lowest failing layer would be reported. The switch converts
	# warnings to errors after compiling, so every project is still built and reported. Only safe with --no-incremental: the switch
	# still writes the outputs, so an incremental rebuild skips the compiler and passes without reporting anything.
	dotnet build --no-incremental -p:RunAnalyzersDuringBuild=true -p:EnforceCodeStyleInBuild=true -p:TreatWarningsAsErrors=false -warnaserror \
		-tl:off -v:q --nologo '-clp:ErrorsOnly;WarningsOnly;NoSummary' || failed=1
fi

if [[ -n $spa_folder ]]; then
	# oxfmt runs before and after the lint. An if that oxfmt wraps needs braces, and only the lint adds them.
	# The fixes of the lint are not formatted. The second run reports every failure of the first one, so the first one prints nothing.
	pnpm --dir "$spa_folder" exec oxfmt > /dev/null 2>&1 || true

	# oxlint.config.ts reads the same switch as the .NET build: without it, oxlint skips the deferred rules for agents
	RunAnalyzersDuringBuild=true pnpm --dir "$spa_folder" exec oxlint --fix --deny-warnings --format=agent || failed=1
	pnpm --dir "$spa_folder" exec oxfmt || failed=1
fi

exit $failed
