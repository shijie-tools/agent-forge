---
name: code-simplifier
description: Use when the user explicitly asks to simplify code, deduplicate logic, consolidate stacked patches, clean up structure, or run a refactoring/simplification audit. Do not auto-trigger after routine edits/features/fixes, or for code review or verification.
---

# Code Simplifier

Lower cognitive load without changing behavior. **Violating the letter of these rules violates their spirit.**

## Boundaries & Standards

- **Explicit only:** Run only on explicit requests to simplify, deduplicate, consolidate stacked patches, clean up structure, or audit refactoring (e.g., after iterative fixes, before merge/release).
- **Never run** automatically after routine edits/features/fixes, for code review, completion verification (`verification-before-completion` skill), or behavior/bug changes (`developing-test-first` skill).
- **Standards:** Defer language, style, and architecture rules to project root files (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, whichever apply), its conventions skill, and active house-style skills.

## Workflow & Scope Tiers

1. **Parallel discovery:** Batch initial read-only reads together (project rules, target diff/files, test coverage).
2. **Scope & read discipline:**
   - **Default (no scope):** Read only recent diff (`git status`, `git diff`, or latest commits) and directly coupled helpers — never unrelated files. Apply local behavior-preserving edits only; note cross-file split ideas without acting.
   - **Targeted (named files/module/subsystem):** Deep-audit convergence, duplication, and boundaries in scope.
   - **Full-repo (explicit repo-wide audit):** Triage via lightweight discovery (layout, search, large/high-churn files) before deep reads. Present a read-only impact-ranked proposal; execute module-by-module after confirmation.
3. **No-op fast path:** If scope is clean or edits yield only marginal cosmetic churn, stop and report `"no worthwhile simplifications found"`.
4. **Structural gate:** Before cross-file splits, module moves, or repo-wide refactors, present a compact proposal for single-reply approval/trimming:
   - `Target` (file/symbol)
   - `Issue` (class)
   - `Cognitive-load gain`
   - `Boundary & dependency direction` (one-way for splits/moves)
   - `Coverage & risk`

## Four Core Principles

Sole criterion: **materially lower cognitive load.** Reject lateral style shuffles with negligible gain.

1. **Single Source of Truth & patch consolidation**
   - Merge duplicate rules, hand-copied derived constants/regexes/maps, and isomorphic repeated traversals.
   - Audit stacked `base + A + B` patches: if generalizing `B` absorbs `A`, delete obsolete branches/helpers.
   - Avoid wrong abstractions: never force-merge branches with distinct semantics or independent change reasons.
   - **Preserve invariants when consolidating:**
     - error types and messages
     - short-circuit and evaluation order
     - side effects
     - public exports and signatures
     - snapshot and golden outputs

2. **Clarity over brevity**
   - Flatten nesting via early returns/guards; drop pass-through wrappers lacking a semantic boundary.
   - Forbid nested ternaries, dense one-liners, and premature abstractions.

3. **Consistency & weeding**
   - Delete dead code, unused parameters, unreachable branches, and stale comments.
   - Enforce new guards/invariants consistently across sibling call sites.

4. **Cohesion-driven splitting**
   - Split only for 2+ independent responsibilities with a one-way dependency boundary — never by line count.

## Two Hats & Verification

```
IRON LAW: NEVER MIX BEHAVIOR CHANGES OR BUG FIXES INTO SIMPLIFICATION
```

- **Two Hats:** Preserve external behavior and public contracts. If a real bug, semantic ambiguity/divergence, or untested edge case surfaces, **stop and report separately** — never smuggle fixes into a refactor.
- **Coverage gate:** If target lacks automated tests, report risk before risky edits; coordinate protection via `developing-test-first` skill.
- **Batched verification:** Group cohesive local edits before running scoped checks (tests, snapshots, lint, typecheck, build) per `verification-before-completion` skill. In role-split workflows, run scoped checks during incremental edits and the full gate **once** before reporting completion or committing.

## Rationalization Prevention

| Excuse | Reality |
|---|---|
| "Fix this small bug too" | Violates Two Hats; report separately. |
| "Merge similar branches with a flag" | Wrong abstraction; keep distinct semantics separate. |
| "Nested ternary / one-liner saves lines" | Shorter != simpler; keep explicit flow. |
| "Long file — split by size" | Split only on 2+ responsibilities + one-way boundary, after confirmation. |
| "No tests — I'll be careful" | Report coverage gap before editing risky paths. |
| "Pure refactor — skip checks" | Prove zero regressions via `verification-before-completion` skill. |
