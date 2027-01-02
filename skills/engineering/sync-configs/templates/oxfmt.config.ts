import { oxfmt } from 'oxc-config-mantine';
import { defineConfig } from 'oxfmt';

export default defineConfig({
  ...oxfmt,
  // The order of imports such as './polyfills' can change what the app does, so it stays as written.
  sortImports: { ...oxfmt.sortImports, sortSideEffects: false },
  ignorePatterns: [
    ...oxfmt.ignorePatterns,
    'dist',
    '*.html',
    '*.yml',
    '*.yaml',
    '*.json',
    '*.jsonc',
    '*.g.ts',
    '*.gen.ts',
    'mockServiceWorker.js',
  ],
});
