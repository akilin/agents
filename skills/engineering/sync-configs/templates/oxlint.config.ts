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
];

// Selectors check what a file imports, not its name. An override for test files would replace the whole
// no-restricted-syntax list, and a file name pattern would miss the test helpers.
const testImport = String.raw`ImportDeclaration[source.value=/^(vitest|@playwright\/test)$/]`;
const inTests = `Program:has(${testImport})`;
const inVitestTests = `Program:has(ImportDeclaration[source.value='vitest'])`;
const inE2eTests = `Program:has(ImportDeclaration[source.value='@playwright/test'])`;
const outsideTests = `Program:not(:has(${testImport}))`;

const visibleText = `${outsideTests} :matches(JSXAttribute[name.name=/^(${visibleTextProps.join('|')})$/] > JSXExpressionContainer, JSXElement > JSXExpressionContainer, CallExpression[callee.object.name='notifications'] > ObjectExpression > Property[key.name=/^(title|message)$/])`;
const literalWithLetters = String.raw`:matches(Literal[value=/\p{L}/u], TemplateLiteral:has(> TemplateElement[value.raw=/\p{L}/u]))`;
const withoutLanguage = `:matches([arguments.length=0], [arguments.0.type='Identifier'][arguments.0.name='undefined'])`;

// Upfront rules. The default rules of oxlint are upfront too.
const upfrontRules: OxlintConfig['rules'] = {
  'no-alert': 'error',
  'react/rules-of-hooks': 'error',
};

const upfrontImports = [
  {
    name: '@mantine/form',
    importNames: ['useForm'],
    message:
      'Use useAppForm: it requires a validation rule for each field (noRule if it needs none).',
  },
  {
    name: '@akilin/api-kit',
    importNames: ['createApi'],
    message:
      'Call the API through api from api.ts (useApi() in components). Do not make a second client.',
  },
];

const upfrontSyntax = [
  {
    selector: `JSXAttribute[name.name='maxLength']`,
    message:
      'Do not use maxLength: it cuts text with no message. Check the length in the form validation and show a message at the field.',
  },
  {
    selector: `CallExpression[callee.property.name='onFieldError'] Identifier[name='setFieldError']`,
    message:
      'Pass form.showFieldError: setFieldError shows nothing if the form does not show the field.',
  },
  {
    selector: `JSXOpeningElement[name.name='form']:not(:has(JSXAttribute[name.name='noValidate']))`,
    message:
      'Add noValidate: the browser shows its validation messages in its own language. Check the values in the form validation.',
  },
  {
    selector: `CallExpression[callee.name='fetch'], MemberExpression[object.name=/^(window|globalThis)$/][property.name='fetch']`,
    message: 'Call the API through api from api.ts (useApi() in components).',
  },
  {
    selector: `AwaitExpression > CallExpression[callee.property.name=/^(on|onFieldError|onStatus|onAnyError|onSuccess|skipDefaultErrorCodeHandler)$/]:has(MemberExpression[property.name=/^(on|onFieldError|onStatus)$/])`,
    message: 'Await .result(): a plain await rejects even when a handler took the error.',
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
    selector: [
      String.raw`CallExpression[callee.object.name='vi'][callee.property.name=/^(mock|doMock)$/][arguments.0.value=/(^|\W)api(-kit)?$/]`,
      `CallExpression[callee.object.name='vi'][callee.property.name=/^(spyOn|stubGlobal)$/] > Literal[value='fetch']`,
    ].join(', '),
    message: 'Fake the API with MSW, so the real api runs. Do not mock api, useApi or fetch.',
  },
  {
    selector: `MemberExpression[property.name='only']:matches([object.name=/^(test|it|describe)$/], [object.property.name='describe'])`,
    message: 'Do not commit a focused test: the other tests do not run.',
  },
  {
    selector: `${inTests} :matches(CallExpression[callee.name='test'], CallExpression[callee.callee.object.name='test']) > :function :matches(IfStatement, SwitchStatement, CatchClause) CallExpression[callee.name='expect']`,
    message:
      'Do not put expect in an if, switch or catch: the test passes when that branch does not run. Write one test for each case, or use test.each.',
  },
  {
    selector: String.raw`${inVitestTests} MemberExpression[property.name=/^to(Match|Throw)\w*Snapshot$/]`,
    message: 'Do not use snapshots. Assert what the user sees.',
  },
  {
    selector: `${inTests} :matches(MemberExpression[property.name='waitForTimeout'], NewExpression[callee.name='Promise'] CallExpression[callee.name='setTimeout'])`,
    message:
      'Do not sleep in a test. Wait for what the user sees with findBy… or a web-first assertion.',
  },
  {
    selector: `${inE2eTests} CallExpression[callee.property.name=/^route(FromHAR|WebSocket)?$/]`,
    message: 'Do not fake the network in E2E tests. Run against the real backend.',
  },
];

// Deferred rules: a coding agent gets them only from format.sh.
const deferredRules: OxlintConfig['rules'] = {
  'no-nested-ternary': 'error',
  'react/jsx-no-literals': [
    'error',
    {
      noStrings: true,
      ignoreProps: true,
      allowedStrings: [' ', '·', '•', '/', '|', '—', '–', '-', ':', ',', '(', ')'],
      restrictedAttributes: visibleTextProps,
    },
  ],
};

const deferredImports = [
  {
    name: '@testing-library/react',
    importNames: ['fireEvent'],
    message: 'Use userEvent.setup(): fireEvent skips the events a real user causes.',
  },
];

const deferredSyntax = [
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
    selector: `CallExpression[callee.object.name='HttpResponse'][callee.property.name='json'] > ObjectExpression > Property[key.name='status'][value.value>=400]`,
    message: 'Build an error response with problem(status, errorCodes.…), not by hand.',
  },
];

// The same variables and switch as in Linting.props.
const { AI_AGENT, AGENT, CLAUDECODE, CODEX_THREAD_ID, GEMINI_CLI, COPILOT_CLI } = process.env;
const isCodingAgent = Boolean(
  AI_AGENT || AGENT || CLAUDECODE || CODEX_THREAD_ID || GEMINI_CLI || COPILOT_CLI
);
const skipDeferredRules = isCodingAgent && process.env.RunAnalyzersDuringBuild !== 'true';

export default defineConfig({
  plugins: ['react', 'typescript', 'oxc'],
  jsPlugins: [{ name: 'eslint-js', specifier: 'oxlint-plugin-eslint' }],
  rules: {
    ...upfrontRules,
    ...(skipDeferredRules ? {} : deferredRules),
    'no-restricted-imports': [
      'error',
      { paths: [...upfrontImports, ...(skipDeferredRules ? [] : deferredImports)] },
    ],
    'eslint-js/no-restricted-syntax': [
      'error',
      ...upfrontSyntax,
      ...(skipDeferredRules ? [] : deferredSyntax),
    ],
  },
  overrides: [
    { files: ['**/*.test.tsx'], rules: { 'react/jsx-no-literals': 'off' } },
    { files: ['src/api/api.ts'], rules: { 'no-restricted-imports': 'off' } },
  ],
});
