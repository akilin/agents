# Review of the oxlint and oxfmt rules

The user wants to approve each rule of the shared frontend configs. The rules came from the user's repos, but the user did not review them one by one. This file holds the work list and the decisions. It is temporary: the last section deletes it.

The plan changed on 2027-01-02. Agents reviewed sections 3 to 13, and the user approved "keep" for every rule without a proposed change. The open decisions are in [lint-rule-changes.md](lint-rule-changes.md), which replaces the rounds of questions below.

The configs under review:

- `skills/engineering/sync-configs/templates/oxlint.config.ts`
- `skills/engineering/sync-configs/templates/oxfmt.config.ts`

## How to run a session

Work on one section per session, unless the user asks for more. The next section is the first one with an open checkbox.

1. Read this file, both configs and [rule-placement.md](rule-placement.md). `GLOSSARY.md` defines **upfront** and **deferred**.
2. Set up the [sandbox](#sandbox).
3. For each rule of the next round, write the example and run it in the sandbox. Show the user only examples that you ran.
4. Ask a round of 5 questions as text in your reply, then stop and wait for the answers. Use the [question format](#question-format).
5. Record the answers in this file before you ask the next round. A new session can then continue after any round.
6. After the last round of the section, [apply the decisions](#apply-the-decisions).
7. Report what changed and name the next section. Do not commit, unless the user asks.

### Answers

- `ok` for a question: accept your recommendation, which can be keep, change or remove.
- `ok` as the whole reply: accept all recommendations of the round.
- `keep` for a question: keep the rule as it is, even if you recommended something else.
- No answer for a question: the rule stays open. Ask again in the next round.
- A question or a doubt from the user is not an answer. Reply to it, and ask again.

### Record a decision

Check the box when the user decides. If the decision is not "keep", add it to the end of the line:

- `- [x] no-debugger: …` means keep.
- `- [x] no-debugger: … **Remove.** <reason of the user>`
- `- [x] no-debugger: … **Change.** <what to change>`

### Question format

Ask one question per rule. Number the questions 1 to 5 in each round. Do not join rules into one question, even if they are similar. Keep a question short when the rule only reports code that is always a bug.

````md
**1. `no-nested-ternary`** (own rule, deferred, no automatic fix)
Reports a ternary inside another ternary.

```ts
// before
const role = level > 1 ? 'admin' : level > 0 ? 'owner' : 'guest';

// after
if (level > 1) return 'admin';
return level > 0 ? 'owner' : 'guest';
```

Recommendation: keep, because <reason>.
````

Each question says:

- the source of the rule (own rule, `@akilin/api-kit`, oxlint default, `oxc-config-mantine` or oxfmt default), and its phase
- what the rule reports or changes
- a realistic before and after, from a React app with Mantine where possible
- whether `oxlint --fix` fixes it
- whether `tsc` also reports the "before" code. The rule is then redundant in TypeScript files.
- a false positive, if you know a realistic one
- your recommendation and its reason. Recommend removal or a change where you see a reason for it.

For a rule of this repo or of api-kit, also say if the phase is correct according to `rule-placement.md`.

### List of always-a-bug rules

Ask about these rules with one list per section, not with one question per rule.

- The list has only rules that report code that is always a bug or invalid. Leave a rule open for the normal rounds if it is about style, has a realistic false positive, or if you recommend a change or removal.
- Use a table: rule, short "before" code that you ran, reported by `tsc`, fixed by `--fix`.
- Below the table, name the rules of the section that you left out, and why. Stop and wait.
- `ok` keeps all rules in the list. If the user names a rule, discuss it and keep the rest.
- Record the answers before the next list.

### Sandbox

Use the latest versions, with the configs of this repo:

```bash
repo=$(git rev-parse --show-toplevel)
sandbox=$(mktemp -d) && cd "$sandbox"
echo '{ "private": true, "type": "module" }' > package.json
echo node_modules > .gitignore   # oxlint checks node_modules without it
printf "minimumReleaseAgeExclude:\n  - '@akilin/api-kit'\n" > pnpm-workspace.yaml
pnpm add --silent oxlint oxlint-plugin-eslint oxlint-tsgolint oxfmt oxc-config-mantine @akilin/api-kit typescript react @types/react
cp "$repo"/skills/engineering/sync-configs/templates/{oxlint.config.ts,oxfmt.config.ts,.editorconfig} .
echo '{ "compilerOptions": { "strict": true, "noEmit": true, "skipLibCheck": true, "jsx": "react-jsx", "module": "esnext", "moduleResolution": "bundler", "types": [] }, "include": ["src"] }' > tsconfig.json
mkdir src
```

Examples with tests also need `vitest @playwright/test @testing-library/react @testing-library/dom @testing-library/user-event @testing-library/jest-dom msw jsdom react-dom @types/react-dom`, and `"lib": ["esnext", "dom"]` in `tsconfig.json`.

Put the examples in `src/`, and run:

```bash
RunAnalyzersDuringBuild=true pnpm exec oxlint --format=agent   # without the variable, the config skips the deferred rules for a coding agent
pnpm exec tsc --pretty false
pnpm exec oxfmt                                                # writes the files
```

- `pnpm exec oxlint --rules -f json` prints the category, the kind of fix and the URL of the docs for each rule.
- Run `oxfmt` in the folder that has the configs. From another folder, it can miss `.editorconfig`.

### Apply the decisions

**Keep** needs no change. For the other decisions:

| Source | Remove | Change |
|---|---|---|
| Own rule | Delete its entry from `oxlint.config.ts`, and each constant that nothing uses after that. | Edit the entry. To change the phase, move the entry between the upfront and the deferred constant. |
| oxlint default | Add `'<rule>': 'off'` to `rules` in `oxlint.config.ts`. | Add the rule with its options to `upfrontRules`. To make it deferred, add it to `deferredDefaultsOff` as `'off'`. |
| `@akilin/api-kit` | The rule is in another repo: `akilin/api-kit`, folder `src/ts/api-kit`. Add the decision to [Follow-ups](#follow-ups). | Same as remove. |
| oxfmt option | Set the option after `...oxfmt` in `oxfmt.config.ts`. | Same as remove. A spread does not merge `sortImports`, so write `sortImports: { ...oxfmt.sortImports, <option> }`. |

Then:

1. Search `skills/`, `instructions/` and `README.md` for prose that repeats or relies on a rule that you removed or changed. Update it in the same change.
2. Run the checks that `AGENTS.md` names for these files: `bash scripts/test-format.sh`, and for `oxlint.config.ts` also `bash scripts/test-test-scripts.sh`. These tests use `no-alert`, `no-nested-ternary`, `no-debugger`, `typescript/prefer-as-const` and some api-kit rules as examples. If you remove one of these rules, use another rule in the test.

## Facts to know before you ask

These facts were checked on 2027-01-01 with oxlint 1.100.0, oxfmt 0.85.0, `oxc-config-mantine` 1.0.3 and `@akilin/api-kit` 0.9.0.

- `oxlint.config.ts` sets no category, so oxlint turns on its default category `correctness`. These rules are the "oxlint defaults" below. Their level is `warn`, but `format.sh` and `spa-test.sh` use `--deny-warnings`, so a warning fails the run.
- All oxlint defaults are upfront, except those in `deferredDefaultsOff`.
- The config uses only the `oxfmt` part of `oxc-config-mantine`. It does not use the `oxlint` part. That part turns several React rules off, and sections 4 and 5 name them.
- The type-aware rules run, because the config has `options: { typeAware: true }` and the sandbox has `oxlint-tsgolint`. Without the package, oxlint stops with exit code 1. They add 0.34 s on 251 files and 0.46 s on 599 files.
- The one-line descriptions below are reminders. Not every one was tested. Trust the output of the sandbox and the docs of the rule.

## Section 1: own rules for app code (11)

The entries of `no-restricted-syntax` and `no-restricted-imports` have no name of their own. The names in quotes identify them in this file.

- [x] `no-alert` (upfront): reports `alert`, `confirm` and `prompt`.
- [x] `react/rules-of-hooks` (upfront): reports a hook in a condition, a loop or a function that is not a component or hook.
- [x] "useAppForm" (upfront): reports the import of `useForm` from `@mantine/form`. The app uses its own `useAppForm`, which requires a validation rule for each field.
- [x] "no maxLength" (upfront): reports the `maxLength` prop. The form validation checks the length and shows a message.
- [x] "noValidate" (upfront): reports a `<form>` without `noValidate`.
- [x] "pass the language" (upfront): reports `toLocaleString`, `toLocaleDateString`, `toLocaleTimeString` and `Intl.*` without a language.
- [x] `no-nested-ternary` (deferred): reports a ternary inside a ternary. `skills/engineering/apply-coding-taste/style/control-flow.md` has the same rule as prose.
- [x] `react/jsx-no-literals` (deferred): reports literal text in JSX and in the props of `visibleTextProps`. Also show the `allowedStrings` and `visibleTextProps` lists. **Change.** Add `nothingFoundMessage` to `visibleTextProps`, and `.`, `…`, `→`, `+` and `*` to `allowedStrings`.
- [x] "text from translations.ts" (deferred): reports literal text that the rule above misses: in an expression, a ternary, a `||` or `??` fallback, and in the `title` and `message` of `notifications`.
- [x] Override: `react/jsx-no-literals` is off in `**/*.test.tsx`.
- [x] Override: `react/rules-of-hooks` is off in `e2e/**`. The rule takes the `use` function of a Playwright fixture for a React hook. **New override**, added after this section.

## Section 2: own rules for tests (8)

- [x] "no focused test" (upfront): reports `test.only`, `it.only`, `describe.only` and `test.describe.only`.
- [x] "no conditional expect" (upfront): reports an `expect` inside an `if`, `switch` or `catch` of a test. **Change.** Remove the import condition, so that it also checks a spec that imports `test` from its own fixtures file.
- [x] "no snapshots" (upfront): reports `toMatchSnapshot` and the similar matchers in Vitest tests.
- [x] "no sleep" (upfront): reports `waitForTimeout`, and `setTimeout` in a `new Promise`, in tests. **Change.** Report `waitForTimeout` in every file. Keep the import condition for `setTimeout`.
- [x] "no fake network in E2E tests" (upfront): reports `route`, `routeFromHAR` and `routeWebSocket` in Playwright tests. **Change.** Also report these methods on `page` and `context` in every file.
- [x] "userEvent, not fireEvent" (upfront): reports the import of `fireEvent` from `@testing-library/react`. **Change.** Move it from deferred to upfront.
- [x] "expected text as a literal" (deferred): reports the import of the translation files in a test.
- [x] "test, not it" (deferred): reports the import of `it` from `vitest`. **New rule**, added in this section.

## Section 3: rules from `@akilin/api-kit` (7)

The source is `restrictedSyntax` and `restrictedImports` in `node_modules/@akilin/api-kit/dist/oxlint.js`. Apart from the override, this repo cannot change them. Read the README of the package before you write the examples.

- [ ] "call the API through api" (upfront): reports `fetch(…)`, `window.fetch` and `globalThis.fetch`. **Open:** item 26 of lint-rule-changes.md.
- [ ] "await .result()" (upfront): reports a plain `await` on a request that has a handler, such as `.on(…)` or `.onFieldError(…)`. **Open:** item 26 of lint-rule-changes.md.
- [ ] "form.showFieldError" (upfront): reports `setFieldError` inside `.onFieldError(…)`. **Open:** item 26 of lint-rule-changes.md.
- [x] "fake the API with MSW" (upfront): reports `vi.mock` of the api module, and `vi.spyOn` or `vi.stubGlobal` of `fetch` or `api`.
- [x] "no second client" (upfront): reports the import of `createApi` from `@akilin/api-kit`.
- [ ] "problem(…) in tests" (deferred): reports `HttpResponse.json` with a status of 400 or higher. **Open:** item 26 of lint-rule-changes.md.
- [x] Override in `oxlint.config.ts`: `no-restricted-imports` is off in `src/api/api.ts`. This also turns off the "useAppForm" and "fireEvent" rules in that file.

## Section 4: React hooks and React Compiler rules (13, oxlint defaults)

"Off in Mantine" means that the `oxlint` part of `oxc-config-mantine` turns the rule off. Its comment gives this reason: the rules report where the compiler cannot optimize, not real defects, and they misreport context objects that hold DOM nodes. Tell the user about it in each question. Ask in the first round if the user's apps use React Compiler, because the answer changes the value of these rules.

- [x] `react/exhaustive-deps`: a dependency is missing from `useEffect`, `useMemo` or `useCallback`. Mantine has an `off` entry for `react-hooks/exhaustive-deps`.
- [x] `react/set-state-in-effect`: a synchronous `setState` in an effect. Off in Mantine. **Decided:** item 8 of lint-rule-changes.md.
- [x] `react/set-state-in-render`: a `setState` during render.
- [x] `react/refs`: a read or write of `ref.current` during render. Off in Mantine.
- [x] `react/purity`: an impure call during render, such as `Math.random()`. Off in Mantine. **Decided:** item 3 of lint-rule-changes.md.
- [x] `react/immutability`: a change to props, state or hook arguments. Off in Mantine.
- [x] `react/globals`: an assignment to a variable outside the component during render. Off in Mantine.
- [x] `react/static-components`: a component that is created inside another component.
- [x] `react/error-boundaries`: JSX inside `try`/`catch`.
- [x] `react/use-memo`: a wrong `useMemo` callback, such as an `async` one. Off in Mantine.
- [x] `react/void-use-memo`: a `useMemo` callback that returns nothing.
- [x] `react/preserve-manual-memoization`: a manual `useMemo` or `useCallback` that the compiler cannot keep. Off in Mantine. **Decided:** item 4 of lint-rule-changes.md.
- [x] `react/incompatible-library`: a library that does not work with the compiler. Off in Mantine. **Decided:** item 5 of lint-rule-changes.md.

## Section 5: other React rules (18, oxlint defaults)

- [x] `react/jsx-key`: a list element without a `key`. **Decided:** item 12 of lint-rule-changes.md.
- [x] `react/no-children-prop`: children passed as the `children` prop. **Decided:** item 7 of lint-rule-changes.md.
- [x] `react/no-danger-with-children`: `dangerouslySetInnerHTML` together with children.
- [x] `react/void-dom-elements-no-children`: children in an element such as `<br>` or `<img>`.
- [x] `react/jsx-no-duplicate-props`: the same prop two times.
- [x] `react/jsx-props-no-spread-multi`: the same object spread two times in one element. **Decided:** item 7 of lint-rule-changes.md.
- [x] `react/jsx-no-undef`: a component that is not defined or imported.
- [x] `react/forward-ref-uses-ref`: `forwardRef` around a component without a `ref` parameter.
- [x] `react/no-this-in-sfc`: `this` in a function component.
- [x] `react/no-render-return-value`: use of the return value of `ReactDOM.render`.
- [x] `react/no-find-dom-node`: `findDOMNode`.
- [x] `react/no-string-refs`: `ref="name"`.
- [x] `react/no-direct-mutation-state`: an assignment to `this.state` in a class component.
- [x] `react/no-did-mount-set-state`: `setState` in `componentDidMount`. **Decided:** item 6 of lint-rule-changes.md.
- [x] `react/no-did-update-set-state`: `setState` in `componentDidUpdate`. **Decided:** item 6 of lint-rule-changes.md.
- [x] `react/no-will-update-set-state`: `setState` in `componentWillUpdate`.
- [x] `react/no-is-mounted`: `isMounted()` in a class component.
- [x] `react/no-unsafe`: the unsafe lifecycle methods, such as `UNSAFE_componentWillMount`.

## Section 6: dead or useless code (15, oxlint defaults)

- [x] `no-unused-vars`: an unused variable, import or parameter. Show how the default options treat parameters, `catch` variables and names that start with `_`. Mantine uses its own options. **Decided:** item 9 of lint-rule-changes.md.
- [x] `no-unused-expressions`: an expression without an effect, such as `a && b();`. Mantine turns it off. **Decided:** item 10 of lint-rule-changes.md.
- [x] `no-unused-private-class-members`: an unused `#member`. **Decided:** item 7 of lint-rule-changes.md.
- [x] `no-unused-labels`: an unused label. **Decided:** item 7 of lint-rule-changes.md.
- [x] `no-unassigned-vars`: a `let` that is read but never assigned.
- [x] `no-unreachable`: code after `return`, `throw`, `break` or `continue`.
- [x] `no-debugger`: `debugger`.
- [x] `no-self-assign`: `a = a`.
- [x] `no-useless-catch`: a `catch` that only throws the same error again. **Decided:** item 7 of lint-rule-changes.md.
- [x] `no-useless-escape`: a backslash that does nothing in a string or regex.
- [x] `no-useless-rename`: `import { a as a }` or `const { a: a } = b`. **Decided:** item 7 of lint-rule-changes.md.
- [x] `no-useless-backreference`: a regex backreference that always matches the empty string.
- [x] `no-extra-boolean-cast`: `if (!!value)`. **Decided:** item 7 of lint-rule-changes.md.
- [x] `no-empty-pattern`: `const {} = value`. **Decided:** item 11 of lint-rule-changes.md.
- [x] `no-empty-static-block`: `static {}` in a class. **Decided:** item 7 of lint-rule-changes.md.

## Section 7: probable bugs (14, oxlint defaults)

- [x] `no-constant-condition`: a condition that never changes, such as `if (true)`.
- [x] `no-constant-binary-expression`: an operand that makes the result constant, such as `(a ?? 1) ?? 2` or `x === {}`.
- [x] `no-cond-assign`: an assignment in a condition, such as `if (a = b)`.
- [x] `no-unsafe-optional-chaining`: `(a?.b).c`, which throws if `a` is undefined.
- [x] `no-unsafe-finally`: `return` or `throw` in `finally`, which hides the first error.
- [x] `no-async-promise-executor`: `new Promise(async …)`.
- [x] `no-eval`: `eval(…)`.
- [x] `no-sparse-arrays`: `[1, , 2]`.
- [x] `no-loss-of-precision`: a number literal that JavaScript cannot store exactly.
- [x] `no-shadow-restricted-names`: a variable with a name such as `undefined` or `NaN`.
- [x] `no-irregular-whitespace`: invisible whitespace characters in the code, such as a non-breaking space. **Decided:** item 1 of lint-rule-changes.md.
- [x] `no-control-regex`: a control character in a regex. **Decided:** item 2 of lint-rule-changes.md.
- [x] `no-empty-character-class`: `[]` in a regex.
- [x] `no-misleading-character-class`: a regex class with a character of more than one code point, such as some emoji.

## Section 8: rare or invalid code (28, oxlint defaults)

`tsc` reports many of these. Say in each question if it does.

- [x] `constructor-super`: a missing or wrong `super()`.
- [x] `no-this-before-super`: `this` before `super()`.
- [x] `no-class-assign`: an assignment to a class name.
- [x] `no-dupe-class-members`: two class members with the same name.
- [x] `getter-return`: a getter without `return`.
- [x] `no-setter-return`: a setter that returns a value.
- [x] `no-const-assign`: an assignment to a `const`.
- [x] `no-func-assign`: an assignment to a function name.
- [x] `no-import-assign`: an assignment to an import.
- [x] `no-global-assign`: an assignment to a global, such as `window = …`.
- [x] `no-ex-assign`: an assignment to the `catch` variable. **Decided:** item 7 of lint-rule-changes.md.
- [x] `no-dupe-keys`: the same key two times in an object.
- [x] `no-duplicate-case`: the same `case` two times.
- [x] `no-dupe-else-if`: an `else if` with a condition that an earlier branch covers.
- [x] `for-direction`: a `for` loop that counts in the wrong direction.
- [x] `no-compare-neg-zero`: `x === -0`.
- [x] `use-isnan`: `x === NaN`.
- [x] `valid-typeof`: `typeof x === 'strnig'`.
- [x] `no-unsafe-negation`: `!a in b`.
- [x] `no-invalid-regexp`: `new RegExp('[')`.
- [x] `no-obj-calls`: a call of `Math` or `JSON` as a function.
- [x] `no-new-native-nonconstructor`: `new Symbol()`.
- [x] `require-yield`: a generator without `yield`.
- [x] `no-nonoctal-decimal-escape`: `'\8'`.
- [x] `no-delete-var`: `delete` of a variable.
- [x] `no-caller`: `arguments.caller` and `arguments.callee`.
- [x] `no-iterator`: `__iterator__`.
- [x] `no-with`: `with (…)`.

## Section 9: TypeScript rules (12, oxlint defaults)

- [x] `typescript/no-non-null-asserted-optional-chain`: `a?.b!`.
- [x] `typescript/no-extra-non-null-assertion`: `a!!`. **Decided:** item 7 of lint-rule-changes.md.
- [x] `typescript/prefer-as-const`: `'a' as 'a'`, where `as const` is enough. **Decided:** item 7 of lint-rule-changes.md.
- [x] `typescript/no-wrapper-object-types`: the types `String`, `Number` and `Boolean` instead of `string`, `number` and `boolean`. **Decided:** item 7 of lint-rule-changes.md.
- [x] `typescript/no-duplicate-enum-values`: two enum members with the same value.
- [x] `typescript/no-unnecessary-parameter-property-assignment`: `this.a = a` for a parameter property, which TypeScript already assigns. **Decided:** item 7 of lint-rule-changes.md.
- [x] `typescript/no-this-alias`: `const self = this`. **Decided:** item 7 of lint-rule-changes.md.
- [x] `typescript/no-useless-empty-export`: `export {}` in a file that has other exports or imports. **Decided:** item 7 of lint-rule-changes.md.
- [x] `typescript/no-unsafe-declaration-merging`: a class and an interface with the same name.
- [x] `typescript/no-misused-new`: `new()` in an interface, or `constructor` as a method of an interface.
- [x] `typescript/prefer-namespace-keyword`: `module A {}` instead of `namespace A {}`.
- [x] `typescript/triple-slash-reference`: `/// <reference … />`. Look at `vite-env.d.ts`, which Vite templates create with such a line. **Decided:** item 7 of lint-rule-changes.md.

## Section 10: oxc rules (14, oxlint defaults)

- [x] `oxc/missing-throw`: `new Error('…');` without `throw`.
- [x] `oxc/only-used-in-recursion`: a parameter that only the recursive call uses.
- [x] `oxc/uninvoked-array-callback`: an array callback that returns a function and does not call it.
- [x] `oxc/bad-min-max-func`: `Math.min(Math.max(100, x), 0)`, which is always 0.
- [x] `oxc/const-comparisons`: comparisons that are always false or redundant, such as `x > 5 && x < 3`.
- [x] `oxc/double-comparisons`: `x === y || x < y` instead of `x <= y`. **Decided:** item 7 of lint-rule-changes.md.
- [x] `oxc/bad-comparison-sequence`: `a == b == c`.
- [x] `oxc/bad-object-literal-comparison`: `x === {}`. `no-constant-binary-expression` reports the same code.
- [x] `oxc/bad-char-at-comparison`: `s.charAt(0) === 'ab'`.
- [x] `oxc/bad-replace-all-arg`: `replaceAll` with a regex without the `g` flag.
- [x] `oxc/bad-match-all-arg`: `matchAll` with a regex without the `g` flag.
- [x] `oxc/bad-array-method-on-arguments`: `arguments.map(…)`.
- [x] `oxc/erasing-op`: `x * 0`.
- [x] `oxc/number-arg-out-of-range`: `toFixed(200)`.

## Section 11: config choices and type-aware rules (18)

The 15 rules need the package `oxlint-tsgolint` and `options: { typeAware: true }` in `oxlint.config.ts`. `tsc` reports none of them.

- [x] Choice: turn the type-aware rules on? **Yes.** If no, check all 15 boxes below with "**Not active.**". If yes, install the package in the sandbox and continue with the rules. Also add the package to the install step in `skills/engineering/sync-configs/SKILL.md`, and to `add_packages` in `scripts/test-format.sh` and `scripts/test-test-scripts.sh`.
- [ ] Choice: `plugins: ['react', 'typescript', 'oxc']`. This list replaces the default list, so the `unicorn` plugin is off. The `jsx-a11y` and `vitest` plugins are off too. Show what each one would add in the category `correctness`. **Decided:** items 17 and 18 of lint-rule-changes.md. **Open:** item 27 of lint-rule-changes.md.
- [x] Choice: only the category `correctness` is on. The other categories, such as `suspicious`, are off.
- [x] `typescript/no-floating-promises`: a promise without `await`, `.catch` or `void`. **Change.** Allow `navigate(…)` of React Router and TanStack Router, and `submit(…)` of React Router, without `await`.
- [x] `typescript/await-thenable`: `await` of a value that is not a promise.
- [x] `typescript/require-array-sort-compare`: `sort()` without a compare function.
- [x] `typescript/no-base-to-string`: an object in a string, which gives `[object Object]`.
- [x] `typescript/restrict-template-expressions`: a value in a template string that is not a string or a similar type.
- [x] `typescript/unbound-method`: a class method passed without its `this`. **Change.** Turn it off in `**/*.test.{ts,tsx}`, because it reports `expect(object.method)`.
- [x] `typescript/no-misused-spread`: a spread of a value that does not spread as expected, such as a promise or a `Map` in an object. **Change.** Allow the spread of a value of the type `string`. The option does not cover a literal type, such as `[...'abc']`.
- [x] `typescript/no-array-delete`: `delete array[0]`.
- [x] `typescript/no-for-in-array`: `for (… in array)`.
- [x] `typescript/no-implied-eval`: `setTimeout('code')`.
- [x] `typescript/no-unsafe-unary-minus`: `-` before a value that is not a number.
- [x] `typescript/no-duplicate-type-constituents`: `string | string`. **Change.** Move it from upfront to deferred.
- [x] `typescript/no-redundant-type-constituents`: a union in which one type covers another, such as `unknown | string`. **Change.** Move it from upfront to deferred.
- [x] `typescript/no-meaningless-void-operator`: `void` before a value that is already `void`. **Change.** Move it from upfront to deferred.
- [x] `typescript/no-useless-default-assignment`: a default value that is never used. **Change.** Move it from upfront to deferred.

## Section 12: oxfmt options from `oxc-config-mantine` (7)

Read `node_modules/oxc-config-mantine/index.js` in the sandbox. "Default" is the value of oxfmt without this preset.

- [x] `printWidth: 100`. Same as the default.
- [x] `singleQuote: true`. The default is `false`. JSX attributes keep double quotes.
- [x] `trailingComma: 'es5'`. The default is `'all'`. The difference: no comma after the last parameter or argument of a function.
- [x] `sortImports`: sorts imports into groups. The default is off. Show the order on a realistic file with `react`, `@mantine/core`, `@/…`, `../…`, `./…` and a CSS module. The names inside the braces stay in their order.
- [ ] `sortImports.sortSideEffects: true`: also moves imports such as `import './styles.css'`. The default is `false`, because the order of these imports can change what the app does. **Open:** item 24 of lint-rule-changes.md.
- [x] `sortImports.newlinesBetween: false`: no blank line between groups, with one exception after the package styles.
- [x] `sortPackageJson: false`. The default is `true`. It has no effect now, because the config ignores `*.json`.

## Section 13: oxfmt defaults and ignored files (17)

- [x] `semi: true`: a semicolon at the end of each statement.
- [ ] Indentation (`tabWidth`, `useTabs`): oxfmt takes it from `.editorconfig`. With the `.editorconfig` template, `.ts`, `.tsx` and `.js` files get 2 spaces, but `.jsx`, `.mjs`, `.cjs` and `.mts` files get 4. The cause is the glob `[*.{js,json,html,hbs,less,css,ts,tsx}]` in the template. This was tested. Ask the user if all of them must get 2. **Open:** item 25 of lint-rule-changes.md.
- [x] `arrowParens: 'always'`: `(x) => x`, not `x => x`.
- [x] `quoteProps: 'as-needed'`: `{ a: 1 }`, not `{ 'a': 1 }`.
- [x] `bracketSpacing: true`: `{ a }`, not `{a}`.
- [x] `objectWrap: 'preserve'`: an object stays on many lines if there is a line break before its first key.
- [x] `bracketSameLine: false`: the `>` of a JSX element with many lines gets its own line.
- [x] `singleAttributePerLine: false`: several JSX attributes can share a line if they fit.
- [x] `jsxSingleQuote: false`: double quotes in JSX attributes.
- [x] `experimentalOperatorPosition: 'end'`: in a long expression, `&&` and `+` stay at the end of the line.
- [x] `endOfLine: 'lf'` and `insertFinalNewline: true`. `.editorconfig` sets the same values.
- [x] `embeddedLanguageFormatting: 'auto'`: also formats code inside template strings, such as CSS and GraphQL.
- [x] `jsdoc`: off, so JSDoc comments keep their form.
- [x] `sortTailwindcss`: off.
- [ ] Ignored by this config: `dist`, `*.html`, `*.yml`, `*.yaml`, `*.json`, `*.css` and `*.g.ts`. **Open:** item 25 of lint-rule-changes.md.
- [x] Ignored by the preset: `*.d.ts`, `*.md`, `*.mdx`, and some paths of the Mantine repo (`packages/*/*/styles.css` and similar, `docs/.next`, `docs/out`).
- [ ] Not ignored: `*.jsonc`, `*.json5`, `*.toml`, `*.scss` and `*.graphql`. This was tested. Ask the user if the config must ignore them like `*.json` and `*.css`. **Open:** item 25 of lint-rule-changes.md.

## Section 14: finish

- [ ] Compare this file with the rules that are active now. Run `RunAnalyzersDuringBuild=true pnpm exec oxlint --print-config` in a new sandbox. Ask about each rule that this file does not have.
- [ ] Run `bash scripts/test-format.sh` and `bash scripts/test-test-scripts.sh`.
- [ ] Show the user the list of all removed and changed rules, and the open follow-ups. The repos that use these configs get the changes with `apm update` and then `/sync-configs`.
- [ ] After the user confirms that the follow-ups have a place outside this file, delete this file and `lint-rule-changes.md`.

## Follow-ups

Decisions that need work in another repo, such as `akilin/api-kit`. Write the rule, the decision and the reason of the user.

- Item 26 of [lint-rule-changes.md](lint-rule-changes.md): four changes in `akilin/api-kit`. The user has not decided on it yet.
