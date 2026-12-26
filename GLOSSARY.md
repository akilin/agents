# agents

Skills and instructions for coding agents. This glossary names the phases in which a coding rule applies.

## Language

**Upfront rule**:
A coding rule that applies during implementation. The implementer has its prose in context, or its check fails the implementer's build or test run.
_Avoid_: early rule

**Deferred rule**:
A coding rule that applies after implementation, in one of the **deferred passes**. It is not optional: people, IDEs and CI always get its check, if it has one.
_Avoid_: late rule

**Deferred passes**:
The **practice pass** and the **conventions pass** together. `apply-coding-taste` runs them after implementation, each with a fresh agent.
_Avoid_: late passes, review phase

**Practice pass**:
The first of the **deferred passes**. It asks if the code has the right design.

**Conventions pass**:
The second of the **deferred passes**. It asks if the code is written our way, and makes only mechanical fixes.
_Avoid_: style pass
