---
name: to-spec
description: "Turn the current conversation into a spec and publish it to the project issue tracker: no interview, just synthesis of what you've already discussed."
disable-model-invocation: true
---

This skill takes the current conversation context and codebase understanding and produces a spec. Don't interview the user; synthesize what you already know. The one exception is the seam check in step 2. For anything else the conversation left open, make a reasonable call and record it in the spec rather than asking.

The issue tracker should have been provided to you. If not, tell the user to run `/setup-akilin-skills`.

## Process

1. Explore the repo to understand the current state of the codebase, if you haven't already. Use the project's domain glossary vocabulary throughout the spec, and respect any ADRs in the area you're touching.

2. Sketch out the seams at which you're going to test the feature. Prefer existing seams to new ones, and keep them few. Test most behavior, including errors, at the highest seam that works without a real server, database or browser: those tests are fast and simple to set up. Then plan a few tests with a real server, database or browser, only for:
   - the happy path, to prove that all the parts work together;
   - behavior that comes from the server, database or browser itself, such as a unique constraint in the database.

Check with the user that these seams match their expectations, and wait for their answer before writing the spec, since the seams shape the Testing Decisions.

3. Write the spec using the template below, then publish it to the project issue tracker.

<spec-template>

## Problem Statement

The problem that the user is facing, from the user's perspective.

## Solution

The solution to the problem, from the user's perspective.

## User Stories

A numbered list of user stories. Each user story should be in the format of:

1. As an <actor>, I want a <feature>, so that <benefit>

<user-story-example>
1. As a mobile bank customer, I want to see balance on my accounts, so that I can make better informed decisions about my spending
</user-story-example>

Cover every aspect of the feature, including edge cases and secondary actors, but make each story distinct: don't pad the list with restatements of the same story.

## Implementation Decisions

A list of implementation decisions that were made. This can include:

- The modules that will be built/modified
- The interfaces of those modules that will be modified
- Technical clarifications from the developer
- Architectural decisions
- Schema changes
- API contracts
- Specific interactions

Don't include specific file paths or code snippets. They may end up being outdated very quickly.

Exception: if a prototype produced a snippet that encodes a decision more precisely than prose can (state machine, reducer, schema, type shape), inline it within the relevant decision and note briefly that it came from a prototype. Trim to the decision-rich parts, not a working demo, just the important bits.

## Testing Decisions

A list of testing decisions that were made. Include:

- A description of what makes a good test (only test external behavior, not implementation details)
- Which modules will be tested
- Prior art for the tests (i.e. similar types of tests in the codebase)

## Out of Scope

A description of the things that are out of scope for this spec.

## Further Notes

Any further notes about the feature.

</spec-template>
