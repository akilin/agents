#!/usr/bin/env bash
# Tests skills/engineering/sync-configs/templates/format.sh, most of them with a fake dotnet and pnpm.
# Needs the .NET SDK, pnpm and network access.
# Usage: bash scripts/test-format.sh [test name]
set -uo pipefail
cd "$(dirname "$0")/.."
source scripts/test-lib.sh

templates=$PWD/skills/engineering/sync-configs/templates

format() { PATH=$work/bin:$PATH ./format.sh > "$work/output" 2>&1; }

format_ok() { format || fail "format.sh failed: $(cat "$work/output")"; }

format_fails() { ! format || fail "format.sh passed: $(cat "$work/output")"; }

make_command_fail() { echo "$1" >> "$work/failing"; }

use_real_pnpm() { rm "$work/bin/pnpm"; }

use_real_dotnet() { rm "$work/bin/dotnet"; }

write_dotnet_app() {
  cp "$templates"/{.editorconfig,Linting.props,BannedSymbols.txt,BannedSymbols.Deferred.txt} .
  echo '<Project><Import Project="Linting.props" /></Project>' > Directory.Build.props
  cat > Directory.Packages.props <<'XML'
<Project>
  <PropertyGroup><ManagePackageVersionsCentrally>true</ManagePackageVersionsCentrally></PropertyGroup>
  <ItemGroup><PackageVersion Include="Microsoft.CodeAnalysis.BannedApiAnalyzers" Version="5.6.0" /></ItemGroup>
</Project>
XML
  echo '<Solution><Project Path="App.csproj" /></Solution>' > App.slnx
  echo '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net11.0</TargetFramework></PropertyGroup></Project>' > App.csproj
  echo "$1" > App.cs
}

write_spa() {
  cp "$templates"/ox{lint,fmt}.config.ts src/spa/
  (cd src/spa && echo '{ "private": true, "type": "module" }' > package.json &&
    add_packages oxlint oxlint-plugin-eslint oxlint-tsgolint oxfmt oxc-config-mantine @akilin/api-kit) || exit 1
  echo node_modules > src/spa/.gitignore
  mkdir src/spa/src
  echo "$1" > src/spa/src/page.ts
}

test_failing_command_does_not_hide_the_findings_of_the_others() {
  make_command_fail 'dotnet format'
  make_command_fail 'dotnet build'
  make_command_fail oxlint
  make_command_fail oxfmt

  format_fails

  expect_output 'finding of dotnet format'
  expect_output 'finding of dotnet build'
  expect_output 'finding of oxlint'
  expect_output 'finding of oxfmt'
}

test_one_failing_command_fails_the_run() {
  local command
  for command in 'dotnet format' 'dotnet build' oxlint oxfmt; do
    echo "$command" > "$work/failing"
    format_fails
  done
}

test_run_without_findings_passes() {
  format_ok

  expect_output 'ran dotnet format'
  expect_output 'ran dotnet build'
  expect_output 'ran oxlint in src/spa'
  expect_output 'ran oxfmt in src/spa'
}

test_repo_without_dotnet_skips_the_dotnet_commands() {
  sed -i 's/^has_dotnet=true$/has_dotnet=false/' format.sh

  format_ok

  expect_output 'ran oxlint in src/spa'
  ! grep -q 'ran dotnet' "$work/output" || fail "format.sh ran dotnet: $(cat "$work/output")"
}

test_repo_without_a_frontend_skips_the_frontend_commands() {
  sed -i 's/^spa_folder=src\/spa$/spa_folder=/' format.sh

  format_ok

  expect_output 'ran dotnet build'
  ! grep -q 'ran ox' "$work/output" || fail "format.sh ran a frontend command: $(cat "$work/output")"
}

test_frontend_commands_run_in_the_folder_of_the_setting() {
  sed -i 's/^spa_folder=src\/spa$/spa_folder=web/' format.sh

  format_ok

  expect_output 'ran oxlint in web'
  expect_output 'ran oxfmt in web'
}

test_run_by_a_coding_agent_reports_a_deferred_ban_that_its_build_skips() {
  export CLAUDECODE=1
  use_real_dotnet
  write_dotnet_app 'namespace App; internal static class Greeter { public static void Greet() => System.Console.WriteLine("hi"); }'
  dotnet build > "$work/output" 2>&1 || fail "the build of the agent failed: $(cat "$work/output")"

  format_fails

  expect_output "error RS0030: The symbol 'Console' is banned"
}

test_build_of_a_coding_agent_reports_an_upfront_ban() {
  export CLAUDECODE=1
  use_real_dotnet
  write_dotnet_app 'namespace App; internal static class Greeter { public static void Greet() => System.Threading.Thread.Sleep(1); }'

  ! dotnet build > "$work/output" 2>&1 || fail "the build of the agent passed: $(cat "$work/output")"

  expect_output "error RS0030: The symbol 'Thread.Sleep(int)' is banned"
}

test_run_by_a_coding_agent_reports_a_deferred_lint_rule() {
  export CLAUDECODE=1
  use_real_pnpm
  write_spa "$deferred_lint_violation"

  format_fails

  expect_output 'src/page.ts:1:41: error eslint(no-nested-ternary)'
}

test_default_lint_rule_fails_the_run() {
  use_real_pnpm
  write_spa 'debugger;'

  format_fails

  expect_output 'src/page.ts:1:1: warning eslint(no-debugger)'
}

test_lint_fixes_are_formatted() {
  use_real_pnpm
  # too long for one line until the lint fix
  write_spa 'export const role = "the owner of the workspace and of all its projects" as "the owner of the workspace and of all its projects"'

  format_ok

  [[ $(cat src/spa/src/page.ts) == "export const role = 'the owner of the workspace and of all its projects' as const;" ]] || fail "page.ts is: $(cat src/spa/src/page.ts)"
}

test_if_that_the_formatter_wraps_gets_braces() {
  use_real_pnpm
  # one line, but too long for the formatter
  write_spa 'export function status(archivedAt?: Date, deletedAt?: Date) { if (archivedAt !== undefined && deletedAt === undefined && archivedAt < new Date()) return "archived"; return "active"; }'

  format_ok

  grep -q 'archivedAt < new Date()) {$' src/spa/src/page.ts || fail "page.ts is: $(cat src/spa/src/page.ts)"
}

run_test() (
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  mkdir -p "$work/bin" "$work/repo/src/spa"
  touch "$work/failing"
  cat > "$work/bin/dotnet" <<FAKE
#!/usr/bin/env bash
echo "ran dotnet \$1"
if grep -qx "dotnet \$1" "$work/failing"; then echo "finding of dotnet \$1"; exit 1; fi
FAKE
  cat > "$work/bin/pnpm" <<FAKE
#!/usr/bin/env bash
[[ \$1 == --dir && \$3 == exec ]] || exit 1
echo "ran \$4 in \$2"
if grep -qx "\$4" "$work/failing"; then echo "finding of \$4"; exit 1; fi
FAKE
  chmod +x "$work/bin/"*
  cp "$templates/format.sh" "$work/repo/"
  cd "$work/repo" || exit 1
  "$1"
)

run_tests format "$@"
