---
name: developing-test-first
description: Use when implementing any feature, bugfix, refactoring, or behavior change, before writing implementation code.
---

# Developing Test-First

Write one failing test, watch it fail for the expected reason, and write the minimal code that makes it pass.

**Core principle:** A test you never watched fail has never proved it catches the bug. **Violating the letter of these rules is violating their spirit.**

## The Iron Law

```text
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

Wrote production code before its test? **Delete it completely and start over.**

- Never `git stash`, comment out, copy aside, or keep pre-test code as "reference" to restore later: pre-existing code biases tests and ships untested branches.
- Delete any exploratory spike before starting test-first.
- Only pure configuration, generated files, or user-approved prototypes skip this cycle.

## Red-Green-Refactor (Scoped)

1. **RED — Write one failing test.** Test one behavior with a clear name, asserting on observable outputs rather than internals. Mock only external boundaries.
2. **Verify RED — Watch it fail (mandatory).** Run **only the targeted test file**. Confirm it fails on the expected assertion—not a syntax, import, or setup error. If it passes immediately, fix the test.
3. **GREEN — Minimal code.** Write the smallest change that passes the test. Add no speculative options, abstractions, or out-of-scope edits.
4. **Verify GREEN — Scoped verification.** Re-run the **targeted test file(s)** until green with clean output. Do **not** run the full repository suite on inner cycles when a pre-commit gate runs once before commit; report any failure you observe by name.
5. **REFACTOR — Clean up within scope.** Remove duplication and clarify names while keeping targeted tests green, then repeat from RED.

## Common Rationalizations

| Excuse | Reality |
|---|---|
| "`git stash` / comment out code, see tests fail, then restore it" | Restoring pre-written code ships untested branches and biases tests. Delete it and drive each branch from RED. |
| "Deleting hours of manually verified work under a deadline is wasteful" | Sunk cost is spent; manual runs are ad-hoc. Knowing the fix makes rebuilding test-first fast. |
| "Too simple to test" or "Tests right after achieve the same thing" | First-run passing tests prove nothing; test-first defines behavior before code biases you. |
| "Run the full test suite now to be safe" | Scoped tests prove your change in seconds; the full gate runs once before commit. |

## Red Flags — STOP and Start Over

- Production code written, stashed, commented out, or kept as reference before its failing test ran
- Skipping RED, or accepting a syntax/import error as RED
- "Manual testing proved it", "spirit not ritual", "pragmatic not dogmatic", or "just this once"

**Any red flag means: delete pre-test code and start from RED.**
