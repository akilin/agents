#!/usr/bin/env bash
# Tests skills/engineering/setup-akilin-skills/test.sh and the test scripts in skills/engineering/sync-configs/templates/,
# with the real test tools in a temporary repo. Needs the .NET SDK, pnpm and network access.
# Usage: bash scripts/test-test-scripts.sh [test name]
set -uo pipefail
cd "$(dirname "$0")/.."
source scripts/test-lib.sh

router=$PWD/skills/engineering/setup-akilin-skills/test.sh
templates=$PWD/skills/engineering/sync-configs/templates
login_required=401

expect_no_output() { ! grep -qF -- "$1" "$work/output" || fail "the output has '$1': $(cat "$work/output")"; }

expect_only_output() { [[ $(cat "$work/output") == "$1" ]] || fail "the output is: $(cat "$work/output")"; }

run() { ./test.sh "$@" > "$work/output" 2>&1; }

run_passes_silently() {
  run "$@" || fail "'test.sh $*' failed: $(cat "$work/output")"
  [[ ! -s $work/output ]] || fail "'test.sh $*' printed: $(cat "$work/output")"
}

run_fails() {
  ! run "$@" || fail "'test.sh $*' passed: $(cat "$work/output")"
  expect_no_output $'\e['
}

write_unit_tests() { printf '%s\n' 'namespace App;' 'public class CalculatorTests {' "$@" '}' > tests/unit-tests/CalculatorTests.cs; }

write_component_test() { cat > "src/spa/src/$1.test.ts"; }

write_e2e_test() { cat > "src/spa/e2e/$1.spec.ts"; }

start_app() {
  node -e "require('http').createServer((_, response) => response.writeHead($1).end()).listen(0, function () { console.log(String(this.address().port)); })" > "$work/port" &
  app_pid=$!
  until [[ -s $work/port ]]; do sleep 0.1; done
  BASE_URL=http://localhost:$(cat "$work/port")
  export BASE_URL
}

passing_component_test="import { test } from 'vitest'; test('logs in (twice) + stays', () => {});"
failing_component_test="import { expect, test } from 'vitest'; test('logs out', () => expect('signed in').toBe('signed out'));"

passing_e2e_test="import { test } from '@playwright/test'; test('logs in (twice) + stays', () => console.log('a log of a passing test'));"
failing_e2e_test="import { expect, test } from '@playwright/test'; test('logs out', () => expect('signed in').toBe('signed out'));"

passing_fact='[Fact] public void Adds() => Assert.Equal(2, 1 + 1);'
failing_fact='[Fact] public void Subtracts() => Assert.Equal(5, 7 - 3);'

test_unknown_target_prints_the_usage() {
  run_fails nope

  expect_output 'usage: ./test.sh unit|integration [filter]'
}

test_too_many_arguments_run_no_test() {
  write_unit_tests "$passing_fact"
  write_component_test login <<< "$passing_component_test"
  write_e2e_test login <<< "$passing_e2e_test"
  start_app "$login_required"

  run_fails unit App.CalculatorTests Adds
  expect_output 'usage: '
  run_fails spa login 'logs in' stays
  expect_output 'usage: '
  run_fails e2e login 'logs in' stays
  expect_output 'usage: '
}

test_passing_unit_tests_print_nothing() {
  write_unit_tests "$passing_fact"

  run_passes_silently unit
}

test_failing_unit_test_prints_only_the_failure() {
  write_unit_tests "$passing_fact" "$failing_fact"

  run_fails unit

  expect_output 'App.CalculatorTests.Subtracts'
  expect_output 'Expected: 5'
  expect_no_output 'Adds'
  expect_no_output 'Build started'
}

test_unit_filter_selects_the_tests_of_a_method_or_class() {
  write_unit_tests "$passing_fact" "$failing_fact"

  run_passes_silently unit App.CalculatorTests.Adds
  run_fails unit App.CalculatorTests
}

test_unit_filter_without_a_match_fails() {
  write_unit_tests "$passing_fact"

  run_fails unit App.Nope

  expect_only_output 'no tests matched: App.Nope'
}

test_run_from_another_folder_works() {
  write_unit_tests "$passing_fact"
  cd / || exit 1

  "$repo/test.sh" unit > "$work/output" 2>&1 || fail "test.sh failed: $(cat "$work/output")"
}

test_passing_component_tests_print_nothing() {
  write_component_test login <<'TS'
import { test } from 'vitest';
test('logs in', () => console.log('a log of a passing test'));
TS

  run_passes_silently spa
}

test_failing_component_test_prints_only_the_failure() {
  write_component_test login <<'TS'
import { test } from 'vitest';
test('logs in', () => console.log('a log of a passing test'));
TS
  write_component_test logout <<'TS'
import { expect, test } from 'vitest';
test('logs out', () => { console.log('a log of a failing test'); expect('signed in').toBe('signed out'); });
TS

  run_fails spa

  expect_output 'FAIL  src/logout.test.ts > logs out'
  expect_output "expected 'signed in' to be 'signed out'"
  expect_output 'a log of a failing test'
  expect_no_output 'a log of a passing test'
  expect_no_output 'Duration'
  expect_no_output '⎯⎯[1/1]⎯'
}

test_spa_filters_select_a_file_and_a_test() {
  write_component_test login <<< "$passing_component_test"
  write_component_test logout <<< "$failing_component_test"

  run_passes_silently spa login
  run_passes_silently spa src/spa/src/login.test.ts
  run_passes_silently spa '' 'logs in (twice) + stays'
  run_passes_silently spa login 'logs in (twice) + stays'
  run_fails spa logout
}

test_spa_filter_without_a_match_fails() {
  write_component_test login <<< "$passing_component_test"

  run_fails spa nope
  expect_only_output 'no tests matched: nope'
  run_fails spa login 'logs out'
  expect_only_output 'no tests matched: login logs out'
}

test_html_dump_has_only_what_a_test_can_use_and_only_once() {
  cat > src/spa/src/page.ts <<'TS'
const icon = `<svg viewBox="0 0 24 24"><path d="M8 12a4 4 0 1 0 8 0"/></svg><img alt="" src="data:image/png;base64,${'iVBORw0K'.repeat(100)}">`;
const row = `<div class="m_row" style="display: block; gap: 4px" data-size="xs" id="mantine-1"><span><label for="mantine-1">Email</label></span>${icon}</div>`;
export const page = `${row.repeat(30)}<div aria-label="Theme" class="m_theme" data-testid="theme">Light</div><button style="display: none">Log out</button>`;
TS
  write_component_test login <<'TS'
// @vitest-environment jsdom
import { screen } from '@testing-library/dom';
import { test } from 'vitest';
import { page } from './page';
test('shows the logout button', async () => {
  document.body.innerHTML = page;
  await screen.findByRole('button', { name: 'Log out' }, { timeout: 10 });
});
TS

  run_fails spa

  expect_output 'Unable to find role="button" and name "Log out"'
  expect_output 'aria-label="Theme"'
  expect_output 'data-testid="theme"'
  expect_output 'style="display: none"'
  expect_output 'Email'
  expect_no_output 'm_row'
  expect_no_output 'gap: 4px'
  expect_no_output 'data-size'
  expect_no_output 'mantine-1'
  expect_no_output 'M8 12a4'
  expect_no_output 'iVBORw0KiVBORw0KiVBORw0K'
  expect_no_output '<span>'
  expect_no_output '@testing-library'
  [[ $(grep -c '^<body>' "$work/output") == 1 ]] || fail "the output does not have the dump one time: $(cat "$work/output")"
}

test_long_html_dump_is_cut() {
  write_component_test login <<'TS'
// @vitest-environment jsdom
import { screen } from '@testing-library/dom';
import { expect, test } from 'vitest';
test('shows the logout button', () => {
  document.body.innerHTML = '<p>Email</p>'.repeat(5000);
  screen.getByText('Log out');
});
test('logs out', () => expect('signed in').toBe('signed out'));
TS

  run_fails spa

  expect_output 'Unable to find an element with the text: Log out'
  expect_output "expected 'signed in' to be 'signed out'"
  (($(wc -c < "$work/output") < 7000)) || fail "the output has $(wc -c < "$work/output") characters"
}

test_passing_e2e_tests_print_nothing() {
  start_app "$login_required"
  write_e2e_test login <<< "$passing_e2e_test"

  run_passes_silently e2e
}

test_e2e_tests_use_the_checked_app() {
  start_app "$login_required"
  write_e2e_test login <<'TS'
import { expect, test } from '@playwright/test';
test('answers', async ({ request }) => expect((await request.get('/api/')).status()).toBe(401));
TS

  run_passes_silently e2e
}

test_failing_e2e_test_prints_only_the_failure() {
  start_app "$login_required"
  write_e2e_test login <<< "$passing_e2e_test"
  write_e2e_test logout <<< "$failing_e2e_test"

  run_fails e2e

  expect_output 'e2e/logout.spec.ts:1:50 › logs out'
  expect_output 'Expected: "signed out"'
  expect_output 'Error Context: src/spa/test-results/'
  expect_no_output 'a log of a passing test'
  expect_no_output 'logs in'
  expect_no_output 'show-trace'
  expect_no_output '────'
}

test_e2e_filters_select_a_file_and_a_test() {
  start_app "$login_required"
  write_e2e_test login <<< "$passing_e2e_test"
  write_e2e_test logout <<< "$failing_e2e_test"

  run_passes_silently e2e login
  run_passes_silently e2e src/spa/e2e/login.spec.ts
  run_passes_silently e2e '' 'logs in (twice) + stays'
  run_passes_silently e2e login 'logs in (twice) + stays'
  run_fails e2e logout
}

test_e2e_filter_without_a_match_fails() {
  start_app "$login_required"
  write_e2e_test login <<< "$passing_e2e_test"

  run_fails e2e nope
  expect_only_output 'no tests matched: nope'
  run_fails e2e login 'logs out'
  expect_only_output 'no tests matched: login logs out'
}

test_e2e_file_with_a_syntax_error_prints_the_error() {
  start_app "$login_required"
  write_e2e_test login <<< 'test('

  run_fails e2e login

  expect_output 'SyntaxError'
}

test_e2e_without_the_app_runs_no_test() {
  export BASE_URL=http://localhost:1
  write_e2e_test login <<< "$failing_e2e_test"

  run_fails e2e

  expect_only_output 'the app does not run: HTTP status 000 from http://localhost:1/api/'
}

test_e2e_with_a_frontend_that_cannot_reach_the_api_runs_no_test() {
  start_app 502
  write_e2e_test login <<< "$failing_e2e_test"

  run_fails e2e

  expect_only_output "the app does not run: HTTP status 502 from $BASE_URL/api/"
}

create_repo() {
  mkdir -p "$repo/scripts" "$repo/tests/unit-tests" "$repo/src/spa/src" "$repo/src/spa/e2e"
  cd "$repo" || exit 1
  cp "$router" test.sh
  cp "$templates"/*-test.sh scripts/
  chmod +x test.sh scripts/*
  echo '{ "test": { "runner": "Microsoft.Testing.Platform" } }' > global.json
  cat > tests/unit-tests/UnitTests.csproj <<'XML'
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net11.0</TargetFramework>
    <OutputType>Exe</OutputType>
    <ImplicitUsings>enable</ImplicitUsings>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="xunit.v3" Version="4.0.4" />
    <Using Include="Xunit" />
  </ItemGroup>
</Project>
XML
  dotnet restore tests/unit-tests -v q || exit 1
  cd src/spa || exit 1
  echo '{ "private": true, "type": "module" }' > package.json
  pnpm add --silent vitest jsdom @testing-library/dom @playwright/test || exit 1
  echo "export default { testDir: 'e2e', use: { baseURL: process.env.BASE_URL } };" > playwright.config.ts
  echo "export default { test: { dir: 'src' } };" > vitest.config.ts
}

run_test() (
  work=$(mktemp -d)
  app_pid=
  trap '[[ -n $app_pid ]] && kill "$app_pid"; rm -rf "$work"' EXIT
  cd "$repo" || exit 1
  rm -f src/spa/src/* src/spa/e2e/*
  export FORCE_COLOR=1
  "$1"
)

fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
repo=$fixture/repo
(create_repo) || exit 1

run_tests 'test scripts' "$@"
