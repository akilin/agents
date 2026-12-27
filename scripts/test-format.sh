#!/usr/bin/env bash
# Tests skills/engineering/sync-configs/templates/format.sh, most of them with a fake dotnet. Needs the .NET SDK and network access.
# Usage: bash scripts/test-format.sh [test name]
set -uo pipefail
cd "$(dirname "$0")/.."
source scripts/test-lib.sh

templates=$PWD/skills/engineering/sync-configs/templates

format() { PATH=$work/bin:$PATH ./format.sh > "$work/output" 2>&1; }

format_ok() { format || fail "format.sh failed: $(cat "$work/output")"; }

format_fails() { ! format || fail "format.sh passed: $(cat "$work/output")"; }

make_dotnet_command_fail() { echo "$1" >> "$work/failing"; }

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

test_failing_dotnet_format_does_not_hide_the_findings_of_the_build() {
  make_dotnet_command_fail format
  make_dotnet_command_fail build

  format_fails

  expect_output 'finding of dotnet format'
  expect_output 'finding of dotnet build'
}

test_one_failing_command_fails_the_run() {
  local command
  for command in format build; do
    echo "$command" > "$work/failing"
    format_fails
  done
}

test_run_without_findings_passes() {
  format_ok

  expect_output 'ran dotnet format'
  expect_output 'ran dotnet build'
}

test_repo_without_dotnet_skips_the_dotnet_commands() {
  sed -i 's/^has_dotnet=true$/has_dotnet=false/' format.sh

  format_ok

  ! grep -q 'ran dotnet' "$work/output" || fail "format.sh ran dotnet: $(cat "$work/output")"
}

test_run_by_a_coding_agent_reports_a_deferred_ban_that_its_build_skips() {
  export CLAUDECODE=1
  use_real_dotnet
  write_dotnet_app 'namespace App; internal static class Greeter { public static void Greet() => System.Console.WriteLine("hi"); }'
  dotnet build > "$work/output" 2>&1 || fail "the build of the agent failed: $(cat "$work/output")"

  format_fails

  expect_output "error RS0030: The symbol 'Console' is banned"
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
  cp "$templates/format.sh" "$work/repo/"
  cd "$work/repo" || exit 1
  "$1"
)

run_tests format "$@"
