# Proposed changes to the oxlint and oxfmt rules

This is the checklist of the changes that the review of [lint-rule-review.md](lint-rule-review.md) proposes, for its sections 3 to 13. It is temporary.

Check the box when the item is decided and done. If the decision differs from the proposal, add it to the end of the item: `**Rejected.** <reason>` or `**Changed.** <what>`.

Where the changes go, unless an item says otherwise:

- **Remove**: `'<rule>': 'off'` in `defaultsOff` of `oxlint.config.ts`, which applies in both phases.
- **Move to deferred**: `'<rule>': 'off'` in `deferredDefaultsOff`. If the rule has options, also add it with its options to `deferredRules`.
- **Add upfront** or **change options**: an entry in `upfrontRules`.
- **Add deferred**: an entry in `deferredRules`. It needs no entry in `deferredDefaultsOff`, because oxlint does not turn these rules on by default.

How we work:

- Go over the items group by group. Each `##` heading below is a group.
- After each group, apply its decisions, run the test scripts that `AGENTS.md` names, and commit to `main`.
- When all items are done, delete this file and `lint-rule-review.md`.

**Decided: the apps use React Compiler**, with the Babel setup (`reactCompilerPreset`). On `demo-app`, all 105 tests pass with it, the JavaScript grows from 199.2 to 203.0 kB (gzip), and the build takes 1.2 s, not 0.5 s. The effect on render speed was not measured. Each app must turn it on in its own `vite.config.ts`.

## Remove

- [x] **1. `no-irregular-whitespace`.** oxfmt already replaces these characters in code. After that, the rule reports only comments. It does not report a zero-width space in a string, which is the harmful case.
- [x] **2. `no-control-regex`.** It reports correct regexes, such as a file name check with `\x00-\x1f` and the removal of ANSI codes with `\x1b`.
- [x] **3. `react/purity`.** It reports `minDate={new Date()}`, which is correct without the compiler. Cost: the config no longer reports `key={Math.random()}`, which is a real bug. With the compiler: keep it upfront. **Changed.** Keep it upfront, because the apps use the compiler.
- [x] **4. `react/preserve-manual-memoization`.** It matters only with the compiler. It never fired in about 15 test cases, and also not on the example of its own docs. With the compiler: move it to deferred. **Changed.** Moved to deferred, because the apps use the compiler.
- [x] **5. `react/incompatible-library`.** It reports each correct call of `useReactTable`, `useVirtualizer` and `watch` of React Hook Form.
- [x] **6. `react/no-did-update-set-state` and `react/no-did-mount-set-state`.** They report valid class code, such as the reset of an error boundary in `componentDidUpdate`.

## Move from upfront to deferred

- [x] **7. 17 cleanup rules.** The code usually works, and the fix is a small edit in one place.
  - Core: `no-useless-catch`, `no-useless-rename`, `no-extra-boolean-cast`, `no-unused-labels`, `no-empty-static-block`, `no-unused-private-class-members`, `no-ex-assign`
  - React: `react/no-children-prop`, `react/jsx-props-no-spread-multi`
  - TypeScript: `typescript/no-extra-non-null-assertion`, `typescript/no-this-alias`, `typescript/no-unnecessary-parameter-property-assignment`, `typescript/no-useless-empty-export`, `typescript/no-wrapper-object-types`, `typescript/prefer-as-const`, `typescript/triple-slash-reference`
  - oxc: `oxc/double-comparisons`
- [x] **8. `react/set-state-in-effect`.** The code works, with one extra render. The rule also reports correct code: `useEffect(() => setMounted(true), [])` and `setLoading(true)` before a request.
- [x] **9. `no-unused-vars`, with new options.** The `sync-configs` skill now removes `noUnusedLocals` and `noUnusedParameters` from the `tsconfig` files of an app, so that `tsc` does not report unused code upfront.
  - Options: `{ argsIgnorePattern: '^_', varsIgnorePattern: '^_', ignoreRestSiblings: true, fix: { imports: 'safe-fix' } }`
  - `ignoreRestSiblings` allows `const { password, ...rest } = user`.
  - `fix.imports` lets `--fix` delete unused imports.
  - The two `^_` patterns are necessary, because an options object drops the built-in exception for `_`.

## Change options, stay upfront

- [x] **10. `no-unused-expressions`.** Upfront: `['error', { allowShortCircuit: true, allowTernary: true }]`. Deferred: `'error'`, which also reports `isOpen && onClose()`. A forgotten call, such as `reset;`, stays upfront.
- [x] **11. `no-empty-pattern`.** `['error', { allowObjectPatternsAsParameters: true }]`. Playwright requires `async ({}, use) => …` for a fixture that uses no other fixture. **Changed.** Only in `e2e/**`: add the option to the existing override that turns off `react/rules-of-hooks`. In app code, the rule keeps its default.
- [x] **12. `react/jsx-key`.** `['error', { checkFragmentShorthand: true, checkKeyMustBeforeSpread: false }]`. It then also reports `<>…</>` in a `map`, which cannot have a key. The second option is necessary, because the first one alone also reports the valid `<Table.Tr {...x} key={x.id} />`.

## Add upfront

- [x] **13. `typescript/return-await`.** `['error', 'error-handling-correctness-only']`. In `try { return save(); } catch {…}`, the `catch` does not run if the promise rejects.
- [x] **14. `typescript/no-misused-promises`.** `['error', { checksVoidReturn: false }]`. `filter(async …)` keeps every item. Without the option, the rule also reports `onClick={async () => …}`.
- [x] **15. `typescript/switch-exhaustiveness-check`.** `['error', { considerDefaultExhaustiveForUnions: true }]`. It reports a `switch` that misses a union member. A deliberately partial `switch` then needs a `default`. The two agents that looked at it disagreed on its value.
- [x] **16. `react/no-unstable-nested-components`.** `['error', { allowAsProps: true }]`. A component that is defined inside another component loses its state on each render. `react/static-components` misses this inside a `map`.
- [x] **17. `vitest` plugin, in an override for `**/*.test.{ts,tsx}`.** It reports a test without an `expect`.
  - `'vitest/expect-expect': ['error', { assertFunctionNames: ['expect*'] }]`, which accepts helpers such as `expectErrorToast`
  - Off, because they repeat our own rules: `vitest/no-conditional-expect`, `vitest/no-focused-tests`
  - Off, because they conflict with our conventions or are noise: `vitest/no-standalone-expect`, `vitest/no-disabled-tests`, `vitest/require-mock-type-parameters`, `vitest/warn-todo`
  - The other default rules of the plugin are on, such as `vitest/valid-expect`. Item 27 is about two of them.
- [x] **18. `unicorn` plugin, in `plugins`.** It finds bugs such as a `removeEventListener` with a new function, which removes nothing. **Rejected.** Only one of its rules is useful here, and that one is rare in React code. Our own rules already cover part of the rest.
  - Off: `unicorn/no-new-array` (reports `new Array(3).fill(0)`), `unicorn/no-useless-spread` (reports `for (const x of [...set])`, where the copy can be deliberate)
  - Deferred: `unicorn/no-useless-fallback-in-spread`, `unicorn/no-useless-length-check`, `unicorn/prefer-set-size`, `unicorn/prefer-string-starts-ends-with`
- [x] **27. Two more default rules of the `vitest` plugin.** Found when item 17 was applied. They are on now.
  - `vitest/valid-title` reports correct tests: `describe(Page, …)`, `describe(Page.name, …)` and `test(name, …)` in a loop. **Decided:** off.
  - `vitest/require-to-throw-message` reports `toThrow()` without a message. Such a test also passes for a wrong error. **Decided:** keep.

## Add deferred

- [x] **19. `typescript/no-deprecated`.** `'error'`. It reports old APIs, such as `z.string().email()`.
- [x] **20. `no-console`.** `['error', { allow: ['warn', 'error'] }]`. It matches the deferred ban of `System.Console` in .NET. One sample test in `scripts/test-test-scripts.sh` uses `console.log`.
- [x] **21. `unicorn/no-array-sort` and `unicorn/no-array-reverse`.** `'error'`. `.sort()` on query data changes the cache. They also report the safe `[...a].sort()`, where the fix is `toSorted()`. They need item 18. **Rejected.** The user sees no need. A narrow selector of our own was also rejected.
- [x] **22. Icon buttons without a name.** A new entry in `deferredSyntax`. It accepts `aria-label`, `aria-labelledby`, `title`, a spread and a `VisuallyHidden` child. It also reports `<ActionIcon>{count}</ActionIcon>`, which has a name. The user accepted this false positive.

  ```text
  JSXElement:not(:has(JSXOpeningElement[name.name='VisuallyHidden'])) > JSXOpeningElement[name.name=/^(ActionIcon|CloseButton|Burger)$/]:not(:has(> JSXAttribute[name.name=/^(aria-label|aria-labelledby|title)$/])):not(:has(> JSXSpreadAttribute))
  ```

- [x] **23. `curly`.** `['error', 'multi-line', 'consistent']`. It requires braces when an `if` wraps, as in `control-flow.md`. The prose stays, because the rule does not cover an `if`/`else` chain without braces. `format.sh` must then run oxfmt, `oxlint --fix`, and oxfmt again. With the current order, oxfmt can wrap an `if` after the lint, so `format.sh` passes and CI fails.

## Formatter

- [x] **24. `sortImports.sortSideEffects: false`.** In `oxfmt.config.ts`, after `...oxfmt`: `sortImports: { ...oxfmt.sortImports, sortSideEffects: false }`. Today oxfmt moves `import './polyfills'` below `App`, and the global CSS below the CSS modules. This changes what the app does.
- [x] **25. Files.**
  - `oxfmt.config.ts`: ignore `*.gen.ts`, `mockServiceWorker.js` and `*.jsonc`.
  - `oxfmt.config.ts`: stop ignoring `*.css`, unless there was a reason to ignore it. This gives one cleanup diff in each repo.
  - `.editorconfig`: replace the glob `[*.{js,json,html,hbs,less,css,ts,tsx}]` with `[*.{js,jsx,mjs,cjs,ts,tsx,mts,cts,json,jsonc,json5,html,hbs,css,less,scss,graphql}]`. Today `.jsx`, `.mjs`, `.cjs`, `.mts` and `.cts` get 4 spaces, not 2.

## `@akilin/api-kit`

- [ ] **26. Four changes in the repo `akilin/api-kit`**, file `src/ts/api-kit/src/oxlint.ts`. **Delayed:** first decide on this item. Only then choose how to do the work: a branch in that repo (recommended), or an issue. This repo gets the changes after a new version of the package is published.
  - [ ] "problem(…) in tests": move it to upfront. Also report `Response.json(…)` and `new HttpResponse(JSON.stringify(…))` with a status of 400 or higher. A hand-written error never reaches the `.on(code)` handler, so the test proves the wrong path. The test `test_lint_rules_of_api_kit_apply_in_their_phase` in this repo and `oxlint.test.ts` in the kit assert the current phase.
  - [ ] "await .result()": follow only the callee chain. Today the rule reports a correct outer request if a callback contains a second request with a handler.
  - [ ] "form.showFieldError": also report `setErrors` in `.onFieldError(…)`.
  - [ ] "call the API through api": also report `global.fetch` and `self.fetch`. In files that import `@playwright/test`, the message must name the `request` fixture, not `api`.
  - Selectors that were tested on 2027-01-02 on small examples. Together they give 0 reports in `demo-app`.

    ```ts
    // problem(…) in tests
    `:matches(CallExpression[callee.object.name=/^(HttpResponse|Response)$/][callee.property.name='json'], NewExpression[callee.name=/^(HttpResponse|Response)$/]:has(> CallExpression[callee.object.name='JSON'][callee.property.name='stringify'])) > ObjectExpression > Property[key.name='status'][value.value>=400]`;
    // await .result(): a handler counts only in the callee chain, up to 7 calls before the last one
    const chain = [0, 1, 2, 3, 4, 5, 6, 7].map((n) => `[${'callee.object.'.repeat(n)}callee.property.name=/^(on|onFieldError|onStatus)$/]`).join(', ');
    `AwaitExpression > CallExpression[callee.property.name=/^(on|onFieldError|onStatus|onAnyError|onSuccess|skipDefaultErrorCodeHandler|finally)$/]:matches(${chain})`;
    // form.showFieldError: form.setErrors, but not a setErrors of useState
    `CallExpression[callee.property.name='onFieldError'] :matches(Identifier[name='setFieldError'], MemberExpression[property.name='setErrors'])`;
    // call the API through api: one entry with Program:not(:has(…)), one with Program:has(…) and the other message
    `Program:not(:has(ImportDeclaration[source.value='@playwright/test'])) :matches(CallExpression[callee.name='fetch'], MemberExpression[object.name=/^(window|globalThis|global|self)$/][property.name='fetch'])`;
    ```

## What was tested

- `test-format.sh` passed on a copy of the repo with almost all changes to this repo. In `test-test-scripts.sh`, 3 of 38 tests failed, for the reasons in items 17 and 20.
- That run did not include item 26, item 22, the new order in `format.sh` of item 23, and the final rule lists of items 17 and 18. These were tried only on small examples. The extra forms in "problem(…) in tests" and the separate Playwright message were not tried.
- The frontend of `demo-app` (66 files, about 3,700 lines) ran on 2027-01-02. It is a reference, not a source of truth.
  - The current config gives 0 reports. The proposed config, with item 22, gives 2, both from item 19: `addListener` and `removeListener` in `src/test-setup.ts`.
  - The rules of items 3, 4 and 5 give 0 reports there, also when they are on.
  - The formatter changes of items 24 and 25 change 2 files: the indentation of `postcss.config.cjs`, and one blank line in `App.tsx`. No `.css` file changes.
