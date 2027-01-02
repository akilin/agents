import { restrictedImports, restrictedSyntax, type Phase } from '@akilin/api-kit/oxlint';
import { defineConfig, type OxlintConfig } from 'oxlint';

const visibleTextProps = [
  'label',
  'title',
  'description',
  'message',
  'placeholder',
  'aria-label',
  'alt',
  'error',
  'nothingFoundMessage',
];

// Selectors check what a file imports, not its name. An override for test files would replace the whole
// no-restricted-syntax list, and a file name pattern would miss the test helpers.
// A spec can import test and expect from its own fixtures file, and not match. So a selector has no import
// condition if the names in it occur only in tests.
const testImport = String.raw`ImportDeclaration[source.value=/^(vitest|@playwright\/test)$/]`;
const inTests = `Program:has(${testImport})`;
const inVitestTests = `Program:has(ImportDeclaration[source.value='vitest'])`;
const inE2eTests = `Program:has(ImportDeclaration[source.value='@playwright/test'])`;
const outsideTests = `Program:not(:has(${testImport}))`;

const visibleText = `${outsideTests} :matches(JSXAttribute[name.name=/^(${visibleTextProps.join('|')})$/] > JSXExpressionContainer, JSXElement > JSXExpressionContainer, CallExpression[callee.object.name='notifications'] > ObjectExpression > Property[key.name=/^(title|message)$/])`;
const literalWithLetters = String.raw`:matches(Literal[value=/\p{L}/u], TemplateLiteral:has(> TemplateElement[value.raw=/\p{L}/u]))`;
const withoutLanguage = `:matches([arguments.length=0], [arguments.0.type='Identifier'][arguments.0.name='undefined'])`;

// Upfront rules. The default rules of oxlint are upfront too, except those in deferredDefaultsOff.
const upfrontRules: OxlintConfig['rules'] = {
  'no-alert': 'error',
  // isOpen && onClose() works, so it is deferred. A statement without a call, such as reset;, is a bug.
  'no-unused-expressions': ['error', { allowShortCircuit: true, allowTernary: true }],
  // <>…</> in a list cannot have a key. Without the second option, the first one turns on a check that reports
  // the valid <Table.Tr {...props} key={id}>.
  'react/jsx-key': ['error', { checkFragmentShorthand: true, checkKeyMustBeforeSpread: false }],
  // A component that is defined inside another one loses its state on each render. A render prop does not.
  'react/no-unstable-nested-components': ['error', { allowAsProps: true }],
  'react/rules-of-hooks': 'error',
  'typescript/no-floating-promises': [
    'error',
    {
      // navigate(…) and submit(…) return a promise, but the app has nothing to wait for.
      allowForKnownSafeCalls: [
        {
          from: 'package',
          package: 'react-router',
          name: ['NavigateFunction', 'navigate', 'SubmitFunction'],
        },
        {
          from: 'package',
          package: '@tanstack/router-core',
          name: ['UseNavigateResult', 'NavigateFn', 'navigate'],
        },
      ],
    },
  ],
  // [...text] is the usual way to split a text into characters. The option covers only the type string:
  // the rule still reports the spread of a literal, such as [...'abc'].
  'typescript/no-misused-spread': ['error', { allow: ['string'] }],
  // The check of void returns reports onClick={async () => …}.
  'typescript/no-misused-promises': ['error', { checksVoidReturn: false }],
  // Reports only a return in a try, where the catch does not run without await.
  'typescript/return-await': ['error', 'error-handling-correctness-only'],
  // A switch that leaves out a case on purpose needs a default.
  'typescript/switch-exhaustiveness-check': ['error', { considerDefaultExhaustiveForUnions: true }],
};

const upfrontImports = [
  {
    name: '@mantine/form',
    importNames: ['useForm'],
    message:
      'Use useAppForm: it requires a validation rule for each field (noRule if it needs none).',
  },
  {
    name: '@testing-library/react',
    importNames: ['fireEvent'],
    message: 'Use userEvent.setup(): fireEvent skips the events a real user causes.',
  },
];

const upfrontSyntax = [
  {
    selector: `JSXAttribute[name.name='maxLength']`,
    message:
      'Do not use maxLength: it cuts text with no message. Check the length in the form validation and show a message at the field.',
  },
  {
    selector: `JSXOpeningElement[name.name='form']:not(:has(JSXAttribute[name.name='noValidate']))`,
    message:
      'Add noValidate: the browser shows its validation messages in its own language. Check the values in the form validation.',
  },
  {
    selector: [
      `CallExpression[callee.property.name=/^toLocale(Date|Time)?String$/]${withoutLanguage}`,
      `:matches(NewExpression, CallExpression)[callee.object.name='Intl']${withoutLanguage}:not(MemberExpression[property.name='resolvedOptions'] > *)`,
    ].join(', '),
    message:
      'Pass the language from translations.ts: without it, the browser language is used, not the selected one.',
  },
  {
    selector: `MemberExpression[property.name='only']:matches([object.name=/^(test|it|describe)$/], [object.property.name='describe'])`,
    message: 'Do not commit a focused test: the other tests do not run.',
  },
  {
    selector: `:matches(CallExpression[callee.name='test'], CallExpression[callee.callee.object.name='test']) > :function :matches(IfStatement, SwitchStatement, CatchClause) CallExpression[callee.name='expect']`,
    message:
      'Do not put expect in an if, switch or catch: the test passes when that branch does not run. Write one test for each case, or use test.each.',
  },
  {
    selector: String.raw`${inVitestTests} MemberExpression[property.name=/^to(Match|Throw)\w*Snapshot$/]`,
    message: 'Do not use snapshots. Assert what the user sees.',
  },
  {
    selector: `:matches(MemberExpression[property.name='waitForTimeout'], ${inTests} NewExpression[callee.name='Promise'] CallExpression[callee.name='setTimeout'])`,
    message:
      'Do not sleep in a test. Wait for what the user sees with findBy… or a web-first assertion.',
  },
  {
    selector: `:matches(${inE2eTests} CallExpression, CallExpression[callee.object.name=/^(page|context)$/])[callee.property.name=/^route(FromHAR|WebSocket)?$/]`,
    message: 'Do not fake the network in E2E tests. Run against the real backend.',
  },
];

// Deferred rules: a coding agent gets them only from format.sh.
const deferredRules: OxlintConfig['rules'] = {
  // Requires braces when the body is on its own line, and in every branch if one branch has them.
  curly: ['error', 'multi-line', 'consistent'],
  'no-console': ['error', { allow: ['warn', 'error'] }],
  'no-nested-ternary': 'error',
  'no-unused-expressions': 'error',
  'no-unused-vars': [
    'error',
    {
      // Options replace the built-in exception for names that start with _, so the two patterns restore it.
      argsIgnorePattern: '^_',
      varsIgnorePattern: '^_',
      ignoreRestSiblings: true,
      fix: { imports: 'safe-fix' },
    },
  ],
  'react/jsx-no-literals': [
    'error',
    {
      noStrings: true,
      ignoreProps: true,
      allowedStrings: ' ·•/|—–-:,().…→+*'.split(''),
      restrictedAttributes: visibleTextProps,
    },
  ],
  'typescript/no-deprecated': 'error',
};

// Default rules of oxlint that are off for everyone.
const defaultsOff: OxlintConfig['rules'] = {
  // oxfmt replaces these characters in code. In a comment they have no effect.
  'no-irregular-whitespace': 'off',
  // A control character in a regex is almost always deliberate, as in a check of a file name.
  'no-control-regex': 'off',
  // Reports each use of a library that React Compiler skips, such as TanStack Table. That is not a mistake.
  'react/incompatible-library': 'off',
  // Both report valid code, such as an error boundary that resets itself.
  'react/no-did-mount-set-state': 'off',
  'react/no-did-update-set-state': 'off',
};

// The vitest plugin turns on its default rules, such as valid-expect. These are the changes to them.
const vitestRules: OxlintConfig['rules'] = {
  // Also accepts a helper of the app, such as expectErrorToast.
  'vitest/expect-expect': ['error', { assertFunctionNames: ['expect*'] }],
  // Selectors above already report these two.
  'vitest/no-conditional-expect': 'off',
  'vitest/no-focused-tests': 'off',
  // These five report valid tests, or are noise.
  'vitest/no-disabled-tests': 'off',
  'vitest/no-standalone-expect': 'off',
  'vitest/require-mock-type-parameters': 'off',
  'vitest/valid-title': 'off',
  'vitest/warn-todo': 'off',
};

// Default rules of oxlint that are deferred. oxlint turns them on, so a coding agent needs an entry that turns them off.
const deferredDefaultsOff: OxlintConfig['rules'] = {
  'no-empty-static-block': 'off',
  'no-ex-assign': 'off',
  'no-extra-boolean-cast': 'off',
  'no-unused-labels': 'off',
  'no-unused-private-class-members': 'off',
  'no-unused-vars': 'off',
  'no-useless-catch': 'off',
  'no-useless-rename': 'off',
  'oxc/double-comparisons': 'off',
  'react/jsx-props-no-spread-multi': 'off',
  'react/no-children-prop': 'off',
  'react/preserve-manual-memoization': 'off',
  'react/set-state-in-effect': 'off',
  'typescript/no-duplicate-type-constituents': 'off',
  'typescript/no-extra-non-null-assertion': 'off',
  'typescript/no-meaningless-void-operator': 'off',
  'typescript/no-redundant-type-constituents': 'off',
  'typescript/no-this-alias': 'off',
  'typescript/no-unnecessary-parameter-property-assignment': 'off',
  'typescript/no-useless-default-assignment': 'off',
  'typescript/no-useless-empty-export': 'off',
  'typescript/no-wrapper-object-types': 'off',
  'typescript/prefer-as-const': 'off',
  'typescript/triple-slash-reference': 'off',
};

const deferredSyntax = [
  {
    selector: `JSXElement:not(:has(JSXOpeningElement[name.name='VisuallyHidden'])) > JSXOpeningElement[name.name=/^(ActionIcon|CloseButton|Burger)$/]:not(:has(> JSXAttribute[name.name=/^(aria-label|aria-labelledby|title)$/])):not(:has(> JSXSpreadAttribute))`,
    message: 'Add an aria-label: a screen reader cannot tell the user what an icon button does.',
  },
  {
    selector: [
      `${visibleText} > ${literalWithLetters}:not(.key)`,
      `${visibleText} > ConditionalExpression > ${literalWithLetters}:not(.test)`,
      `${visibleText} > LogicalExpression > ${literalWithLetters}.right`,
    ].join(', '),
    message:
      'Take the text from translations.ts (untranslated.ts if it is the same in every language).',
  },
  {
    selector: String.raw`${inTests} ImportDeclaration[importKind!='type'][source.value=/\/translations\/(translations|en|uk|untranslated)(\.ts)?$/]`,
    message:
      'Write the expected text as a literal. A text from production code compares the app with itself.',
  },
  {
    selector: `ImportDeclaration[source.value='vitest'] > ImportSpecifier[imported.name='it']`,
    message: 'Use test, not it.',
  },
];

// The same variables and switch as in Linting.props.
const { AI_AGENT, AGENT, CLAUDECODE, CODEX_THREAD_ID, GEMINI_CLI, COPILOT_CLI } = process.env;
const isCodingAgent = Boolean(
  AI_AGENT || AGENT || CLAUDECODE || CODEX_THREAD_ID || GEMINI_CLI || COPILOT_CLI
);
const skipDeferredRules = isCodingAgent && process.env.RunAnalyzersDuringBuild !== 'true';

const isActive = ({ phase }: { phase: Phase }) => phase === 'upfront' || !skipDeferredRules;
const apiKitImports = restrictedImports.filter(isActive).map((x) => x.rule);
const apiKitSyntax = restrictedSyntax.filter(isActive).map((x) => x.rule);

export default defineConfig({
  // Needs the package oxlint-tsgolint.
  options: { typeAware: true },
  plugins: ['react', 'typescript', 'oxc'],
  jsPlugins: [{ name: 'eslint-js', specifier: 'oxlint-plugin-eslint' }],
  rules: {
    ...defaultsOff,
    ...upfrontRules,
    ...(skipDeferredRules ? deferredDefaultsOff : deferredRules),
    'no-restricted-imports': [
      'error',
      {
        paths: [...upfrontImports, ...apiKitImports],
      },
    ],
    'eslint-js/no-restricted-syntax': [
      'error',
      ...upfrontSyntax,
      ...(skipDeferredRules ? [] : deferredSyntax),
      ...apiKitSyntax,
    ],
  },
  overrides: [
    { files: ['**/*.test.tsx'], rules: { 'react/jsx-no-literals': 'off' } },
    // expect(object.method) passes a method without its this, but does not call it.
    { files: ['**/*.test.{ts,tsx}'], rules: { 'typescript/unbound-method': 'off' } },
    { files: ['**/*.test.{ts,tsx}'], plugins: ['vitest'], rules: vitestRules },
    {
      files: ['e2e/**'],
      rules: {
        // Playwright requires async ({}, use) => … for a fixture that uses no other fixture.
        'no-empty-pattern': ['error', { allowObjectPatternsAsParameters: true }],
        // The rule takes the use function of a Playwright fixture for a React hook.
        'react/rules-of-hooks': 'off',
      },
    },
    { files: ['src/api/api.ts'], rules: { 'no-restricted-imports': 'off' } },
  ],
});
