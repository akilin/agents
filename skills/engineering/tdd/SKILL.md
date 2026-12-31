---
name: tdd
description: Test-driven development. Use when the user wants to use TDD, or wants tests written before the code.
---

# Test-Driven Development

TDD is the red → green loop: write a failing test, watch it fail for the expected behavioral reason, then write the minimal code that makes it pass. Refactoring is out of scope for this skill, both during the loop and after it.

Core principle: if you didn't watch the test fail before writing the implementation, you don't know if it tests the right thing.

Every section applies on every cycle: consult them before and during the loop, not after.

When exploring the codebase, read `GLOSSARY.md` (if it exists) so test names and interface vocabulary match the domain language, and respect ADRs in the area you're touching.

## Core Rules

- Never weaken, skip, or delete a test, or change its expected values, to make a failing test pass without the user's confirmation.
- Never disable parallelization or add retries to hide flakiness.
- Coverage is not a goal. Don't add tests just to raise it.

## What a good test is

A good test verifies behavior through a public interface and reads like a specification: "user with valid cart can checkout". The code behind it can change entirely; the test shouldn't.

## Test Behavior, Not Implementation

A test is a claim about what users of the code can observe through its interface: return values, errors, state they can read back, and effects on outside systems. Private helpers, internal call order, and intermediate data are implementation.

## Seams: where tests go

A **seam** is the interface where you observe behavior without reaching inside. Tests live at seams, never against internals.

**Choose the seams before writing any test.** Use the seams that the spec or ticket names. Otherwise, use the existing seam when the code already has tests at one. When the work needs a new seam or the choice is unclear, propose the seams to the user, each with a one-line note on what it catches and what it misses, and get them confirmed. If you can't ask, e.g. as a subagent, pick the seam yourself and name it in your report. Choosing seams up front puts the testing effort on critical paths and complex logic instead of every edge case.

When the shape of the interface itself is in question (how deep the module is, where the seam belongs), call the Skill tool with "codebase-design" for the vocabulary. It is a reference to consult, not a session to run.

## Anti-patterns

- **Implementation-coupled**: mocks internal collaborators, tests private methods, or verifies through a side channel (querying the database instead of using the interface). The tell: the test breaks on a refactor that didn't change behavior.
- **Tautological**: the assertion recomputes the expected value the way the code does (`expect(add(a, b)).toBe(a + b)`), so it can never disagree with the code. Take expected values from an independent source: a known-good literal, a worked example, the spec.
- **Mock drift**: a boundary mock returns, raises or writes something the real dependency never would, so the test passes against behaviour that doesn't exist. Take the mock's behaviour from an independent source of truth too: a recorded response, the dependency's docs or types, a contract test.
- **Unproven change**: the name claims that an action changes something, but the test checks only the state after the action. If that state was already there, the test passes without the change. Make Arrange guarantee a different starting state, or assert the starting state before the action. Red does not always expose this: the test can fail only because the button or method does not exist yet.
- **Horizontal slicing**: writing all tests first, then all implementation. Bulk tests verify _imagined_ behavior and lock in test structure before you understand the implementation. Work in vertical slices instead: one test, one implementation, repeat, each cycle informed by the last.

## Rules of the loop

- **One slice at a time.** One seam, one test, one minimal implementation per cycle.
- **Red before green.** Write the failing test first, confirm it fails for the expected reason, then write the simplest code that makes it pass.
- **Confirm the test fails for the expected behavioral reason.** If it fails due to a non-behavioral problem (typo, import error, compile error, incorrect setup), fix the test and rerun until the failure is meaningful. Do not proceed to Green until the failing test is valid.
- **Don't anticipate future tests or add speculative features.** Only write the code needed to make the current test pass.
- **Run only the tests you need.** In Red, run just the new test. In Green, run its whole test file to catch nearby regressions. Save the full suite for the end.

## Definition of done

Done means all of these are true:

- Every behavior you implemented went through the loop in this order: you wrote the test, watched it fail for the expected behavioral reason, wrote the simplest code that makes it pass, then watched it pass.
- No implementation code exists beyond what a failing test required.
- After the last slice, the full test suite passed.

A test written after its implementation does not count, even if it passes, because it never showed it could fail. If you find that you wrote code before its test, the slice is not done. Revert or stash that code, run the test and watch it fail for the expected reason, then restore the code and watch the test pass.
