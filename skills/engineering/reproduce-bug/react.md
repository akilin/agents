# React

Levels below the browser:

1. **Component test** with the project's runner and React Testing Library. Mock the network the way the project does, with the saved responses.
2. **Unit test** for a function, hook, reducer or selector.

You've gone too low if the bug needs routing, real layout, focus or timing, or several components, and the test fails only when you fake them.

If nothing lower works, write a Playwright e2e test with the project's setup. If the project has no Playwright, ask before you add it.
