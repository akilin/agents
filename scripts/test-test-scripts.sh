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
http_ok=200

expect_no_output() { ! grep -qF -- "$1" "$work/output" || fail "the output has '$1': $(cat "$work/output")"; }

expect_only_output() { [[ $(cat "$work/output") == "$1" ]] || fail "the output is: $(cat "$work/output")"; }

expect_no_test_ran() { [[ ! -e src/spa/e2e/ran ]] || fail "a test ran"; }

run() { ./test.sh "$@" > "$work/output" 2>&1; }

run_passes_silently() {
  run "$@" || fail "'test.sh $*' failed: $(cat "$work/output")"
  [[ ! -s $work/output ]] || fail "'test.sh $*' printed: $(cat "$work/output")"
}

run_fails() {
  ! run "$@" || fail "'test.sh $*' passed: $(cat "$work/output")"
  expect_no_output $'\e['
}

write_dotnet_tests() { printf '%s\n' 'namespace App;' "public class $2 {" "${@:3}" '}' > "$1/$2.cs"; }

write_unit_tests() { write_dotnet_tests tests/unit-tests CalculatorTests "$@"; }

write_component_test() { cat > "src/spa/src/$1.test.ts"; }

write_page() { printf '%s\n' "$@" > src/spa/src/page.ts; }

write_e2e_test() { cat > "src/spa/e2e/$1.spec.ts"; }

start_app() {
  node -e "require('http').createServer((_, response) => response.writeHead($1).end()).listen(0, function () { console.log(String(this.address().port)); })" > "$work/port" &
  app_pid=$!
  until [[ -s $work/port ]]; do sleep 0.1; done
  BASE_URL=http://localhost:$(cat "$work/port")
  export BASE_URL
}

passing_component_test="import { expect, test } from 'vitest'; test('logs in (twice) + stays', () => { console.warn('a log of a passing test'); expect('signed in').toBe('signed in'); });"
failing_component_test="import { expect, test } from 'vitest'; test('logs out', () => expect('signed in').toBe('signed out'));"

lint_violation="window.alert('saved');"
type_error="export const age: number = 'forty';"

passing_e2e_test="import { test } from '@playwright/test'; test('logs in (twice) + stays', () => console.log('a log of a passing test'));"
failing_e2e_test="import { expect, test } from '@playwright/test'; test('logs out', () => expect('signed in').toBe('signed out'));"

marking_e2e_test="import { writeFileSync } from 'node:fs'; import { test } from '@playwright/test'; test('runs', () => writeFileSync('e2e/ran', ''));"

passing_fact='[Fact] public void Adds() => Assert.Equal(2, 1 + 1);'
failing_fact='[Fact] public void Subtracts() => Assert.Equal(5, 7 - 3);'

test_unknown_target_prints_the_usage() {
  run_fails nope
  expect_output 'usage: ./test.sh unit|integration [filter]'
  expect_output './test.sh spa|e2e [file filter] [test name]'
  run_fails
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

test_unit_tests_of_a_new_clone_run_without_a_restore_before() {
  write_unit_tests "$passing_fact"
  rm -rf tests/unit-tests/{bin,obj}

  run_passes_silently unit
}

test_failing_unit_test_prints_only_the_failure() {
  write_unit_tests "$passing_fact" "$failing_fact"

  run_fails unit

  expect_output 'App.CalculatorTests.Subtracts'
  expect_output 'Expected: 5'
  expect_no_output 'Adds'
  expect_no_output 'Running tests from'
  expect_no_output 'Exit code:'
  expect_no_output 'at System.Reflection.'
  expect_no_output "$repo"
}

test_dotnet_build_error_prints_only_the_error() {
  write_unit_tests 'nonsense'

  run_fails unit

  expect_output 'tests/unit-tests/CalculatorTests.cs(4,'
  expect_no_output 'UnitTests.csproj'
  expect_no_output 'Build failed with exit code'
}

test_integration_runs_its_own_project() {
  write_unit_tests "$passing_fact"
  write_dotnet_tests tests/integration DatabaseTests "$passing_fact" "$failing_fact"

  run_passes_silently integration App.DatabaseTests.Adds
  run_fails integration
  expect_output 'App.DatabaseTests.Subtracts'
}

test_unit_filter_selects_the_tests_of_a_method_or_class() {
  write_unit_tests "$passing_fact" "$failing_fact"

  run_passes_silently unit App.CalculatorTests.Adds
  run_fails unit App.CalculatorTests
  expect_output 'App.CalculatorTests.Subtracts'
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
  write_component_test login <<< "$passing_component_test"

  run_passes_silently spa
}

test_failing_component_test_prints_only_the_failure() {
  write_component_test login <<< "$passing_component_test"
  write_component_test logout <<'TS'
import { expect, test } from 'vitest';
test('logs out', () => { console.log('a log of a failing test'); expect('signed in').toBe('signed out'); });
TS

  run_fails spa

  expect_output 'FAIL  src/logout.test.ts > logs out'
  expect_output "expected 'signed in' to be 'signed out'"
  expect_output 'a log of a failing test'
  expect_no_output 'a log of a passing test'
  expect_no_output 'RUN'
  expect_no_output 'Test Files'
  expect_no_output 'Start at'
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
  expect_only_output 'no tests matched, or all are skipped: nope'
  run_fails spa login 'logs out'
  expect_only_output 'no tests matched, or all are skipped: login logs out'
}

test_upfront_lint_rule_fails_a_full_spa_run_of_a_coding_agent() {
  write_component_test login <<< "$passing_component_test"
  write_page "$lint_violation"

  CLAUDECODE=1 run_fails spa

  expect_output 'src/page.ts:1:1: error eslint(no-alert)'
}

test_full_spa_run_with_a_type_error_fails() {
  write_component_test login <<< "$passing_component_test"
  write_page "$type_error"

  run_fails spa

  expect_output 'src/page.ts(1,14): error TS2322'
}

test_full_spa_run_prints_lint_and_type_errors_together() {
  write_component_test login <<< "$passing_component_test"
  write_page "$lint_violation" "$type_error"

  run_fails spa

  expect_output 'eslint(no-alert)'
  expect_output 'error TS2322'
}

test_filtered_spa_run_ignores_lint_and_type_errors() {
  write_component_test login <<< "$passing_component_test"
  write_page "$lint_violation" "$type_error"

  run_passes_silently spa login
  run_passes_silently spa '' 'logs in'
}

test_failing_component_test_stops_the_run_before_lint_and_type_check() {
  write_component_test logout <<< "$failing_component_test"
  write_page "$lint_violation" "$type_error"

  run_fails spa

  expect_output "expected 'signed in' to be 'signed out'"
  expect_no_output 'eslint(no-alert)'
  expect_no_output 'error TS2322'
}

test_default_lint_rule_fails_a_full_spa_run_of_a_coding_agent() {
  write_component_test login <<< "$passing_component_test"
  write_page 'debugger;'

  CLAUDECODE=1 run_fails spa

  expect_output 'src/page.ts:1:1: warning eslint(no-debugger)'
}

test_deferred_lint_rule_does_not_fail_a_spa_run_of_a_coding_agent() {
  local variable
  write_component_test login <<< "$passing_component_test"
  write_page "$deferred_lint_violation"

  run_fails spa
  expect_output 'eslint(no-nested-ternary)'
  for variable in AI_AGENT AGENT CLAUDECODE CODEX_THREAD_ID GEMINI_CLI COPILOT_CLI; do
    (export "$variable=1"; run_passes_silently spa) || fail "$variable does not mark a coding agent"
  done
  CLAUDECODE=1 RunAnalyzersDuringBuild=true run_fails spa
  expect_output 'eslint(no-nested-ternary)'
}

test_lint_rules_of_api_kit_apply_in_their_phase() {
  write_component_test login <<< "$passing_component_test"
  write_page "export const save = () => fetch('/api/users');"

  CLAUDECODE=1 run_fails spa
  expect_output 'Call the API through api'

  write_page "declare const HttpResponse: { json: (body: object, init: object) => void };" \
    "export const conflict = () => HttpResponse.json({}, { status: 409 });"

  CLAUDECODE=1 run_passes_silently spa
  run_fails spa
  expect_output 'Build an error response with problem'
  CLAUDECODE=1 RunAnalyzersDuringBuild=true run_fails spa
  expect_output 'Build an error response with problem'

  write_page "import { createApi } from '@akilin/api-kit';" 'export const api = createApi;'
  CLAUDECODE=1 run_fails spa
  expect_output 'Do not make a second client'
}

test_html_dump_has_only_what_a_test_can_use_and_only_once() {
  cat > src/spa/src/page.ts <<'TS'
const icon = `<svg viewBox="0 0 24 24"><path d="M8 12a4 4 0 1 0 8 0"/></svg><img alt="" src="data:image/png;base64,${'iVBORw0K'.repeat(100)}">`;
const row = `<div class="m_row" style="display: block; gap: 4px" data-size="xs" id="mantine-1"><span><label for="mantine-1">Email</label></span>${icon}</div>`;
export const page = `${row.repeat(30)}<div aria-label="Theme" class="m_theme" data-testid="theme">Light</div><button style="display: none">Log out</button><button style="visibility: hidden">Leave</button><div class="m_empty"></div><svg aria-label="Offline"><path d="M1"/></svg>`;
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
  expect_output 'style="visibility: hidden"'
  expect_output 'aria-label="Offline"'
  expect_output 'Email'
  expect_no_output 'm_row'
  expect_no_output 'gap: 4px'
  expect_no_output 'data-size'
  expect_no_output 'mantine-1'
  expect_no_output 'M8 12a4'
  expect_no_output 'iVBORw0KiVBORw0KiVBORw0K'
  expect_no_output '<span>'
  expect_no_output '<div>'
  expect_no_output '<div/>'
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

test_long_list_of_roles_is_cut() {
  write_component_test login <<'TS'
// @vitest-environment jsdom
import { screen } from '@testing-library/dom';
import { test } from 'vitest';
test('shows the logout button', () => {
  document.body.innerHTML = '<button>Edit</button>'.repeat(5000);
  screen.getByRole('button', { name: 'Log out' });
});
TS

  run_fails spa

  expect_output 'Here are the accessible roles:'
  expect_output 'Name "Edit":'
  expect_output '<body>'
  (($(wc -c < "$work/output") < 9000)) || fail "the output has $(wc -c < "$work/output") characters"
}

test_target_without_tests_fails() {
  start_app "$http_ok"

  run_fails unit
  expect_only_output 'no tests found'
  run_fails spa
  expect_only_output 'no tests found'
  run_fails e2e
  expect_only_output 'no tests found'
}

test_filter_that_matches_only_skipped_tests_fails() {
  start_app "$http_ok"
  write_component_test login <<< "import { test } from 'vitest'; test.skip('logs in', () => {});"
  write_e2e_test login <<< "import { test } from '@playwright/test'; test.skip('logs in', () => {});"

  run_fails spa login
  expect_only_output 'no tests matched, or all are skipped: login'
  run_fails e2e login
  expect_only_output 'no tests matched, or all are skipped: login'
}

test_passing_e2e_tests_print_nothing() {
  start_app "$http_ok"
  write_e2e_test login <<< "$passing_e2e_test"

  run_passes_silently e2e
}

test_e2e_tests_use_the_checked_app() {
  local unusual_status=418
  start_app "$unusual_status"
  write_e2e_test login <<TS
import { expect, test } from '@playwright/test';
test('answers', async ({ request }) => expect((await request.get('/api/')).status()).toBe($unusual_status));
TS

  run_passes_silently e2e
}

test_e2e_without_a_base_url_uses_the_dev_server() {
  unset BASE_URL
  mkdir "$work/bin"
  printf '%s\n' '#!/usr/bin/env bash' '[[ ${*: -1} == http://localhost:3000/api/ ]] && echo 200' > "$work/bin/curl"
  chmod +x "$work/bin/curl"
  PATH=$work/bin:$PATH
  write_e2e_test login <<'TS'
import { expect, test } from '@playwright/test';
test('has the URL', ({ baseURL }) => expect(baseURL).toBe('http://localhost:3000'));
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
  expect_no_output 'Running 2 tests'
  expect_no_output '✘'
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

test_failing_e2e_run_shows_the_console_output_only_with_a_filter() {
  start_app "$login_required"
  write_e2e_test logout <<'TS'
import { expect, test } from '@playwright/test';
import { signOut } from './sign-out';
test('logs out', () => expect(signOut()).toBe('signed out'));
TS
  echo "export function signOut() { console.log('a log of a failing test'); return 'signed in'; }" > src/spa/e2e/sign-out.ts

  run_fails e2e
  expect_no_output 'a log of a failing test'
  run_fails e2e logout
  expect_output 'a log of a failing test'
}

test_e2e_filters_are_plain_text() {
  start_app "$login_required"
  mkdir 'src/spa/e2e/(auth)'
  write_e2e_test '(auth)/login' <<TS
import { test } from '@playwright/test';
test.describe('login page', () => { test('logs in', () => {}); });
TS

  run_passes_silently e2e 'src/spa/e2e/(auth)/login.spec.ts' 'login page › logs in'
}

test_e2e_filter_without_a_match_fails() {
  start_app "$login_required"
  write_e2e_test login <<< "$passing_e2e_test"

  run_fails e2e nope
  expect_only_output 'no tests matched, or all are skipped: nope'
  run_fails e2e login 'logs out'
  expect_only_output 'no tests matched, or all are skipped: login logs out'
}

test_e2e_file_with_a_syntax_error_prints_the_error() {
  start_app "$login_required"
  write_e2e_test login <<< 'test('

  run_fails e2e login

  expect_output 'SyntaxError'
}

test_e2e_without_the_app_runs_no_test() {
  export BASE_URL=http://localhost:1
  write_e2e_test login <<< "$marking_e2e_test"

  run_fails e2e

  expect_no_test_ran
  expect_only_output 'the app does not run: HTTP status 000 from http://localhost:1/api/'
}

test_e2e_with_a_frontend_that_cannot_reach_the_api_runs_no_test() {
  start_app 502
  write_e2e_test login <<< "$marking_e2e_test"

  run_fails e2e

  expect_no_test_ran
  expect_only_output "the app does not run: HTTP status 502 from $BASE_URL/api/"
}

create_repo() {
  mkdir -p "$repo/scripts" "$repo/tests/unit-tests" "$repo/tests/integration" "$repo/src/spa/src" "$repo/src/spa/e2e"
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
    <IsTestProject>true</IsTestProject>
    <ImplicitUsings>enable</ImplicitUsings>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="xunit.v3" Version="4.0.4" />
    <Using Include="Xunit" />
  </ItemGroup>
</Project>
XML
  cp tests/unit-tests/UnitTests.csproj tests/integration/IntegrationTests.csproj
  dotnet restore tests/unit-tests -v q && dotnet restore tests/integration -v q || exit 1
  cd src/spa || exit 1
  echo '{ "private": true, "type": "module" }' > package.json
  add_packages vitest jsdom @testing-library/dom @playwright/test oxlint oxlint-plugin-eslint oxlint-tsgolint typescript @akilin/api-kit || exit 1
  cp "$templates/oxlint.config.ts" .
  echo node_modules > .gitignore
  echo '{ "compilerOptions": { "noEmit": true, "skipLibCheck": true, "module": "esnext", "moduleResolution": "bundler", "lib": ["ES2023", "DOM"], "types": [] }, "include": ["src"] }' > tsconfig.app.json
  echo '{ "files": [], "references": [{ "path": "./tsconfig.app.json" }] }' > tsconfig.json
  echo "export default { testDir: 'e2e', use: { baseURL: process.env.BASE_URL, trace: 'on' } };" > playwright.config.ts
  echo "export default { test: { dir: 'src' } };" > vitest.config.ts
}

run_test() (
  work=$(mktemp -d)
  app_pid=
  trap '[[ -n $app_pid ]] && kill "$app_pid"; rm -rf "$work"' EXIT
  cd "$repo" || exit 1
  rm -rf src/spa/src/* src/spa/e2e/* tests/*/*.cs
  export FORCE_COLOR=1
  unset AI_AGENT AGENT CLAUDECODE CODEX_THREAD_ID GEMINI_CLI COPILOT_CLI
  "$1"
)

fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
repo=$fixture/repo
(create_repo) || exit 1

run_tests 'test scripts' "$@"
