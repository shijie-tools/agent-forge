---
name: verification-before-completion
description: Use when about to claim work is complete, fixed, or passing, or before committing, pushing, opening a PR, or reporting a subagent's task as done.
---

# Verification Before Completion

**Core principle:** Evidence before claims, always. **Violating the letter of this rule is violating its spirit.**

## The Iron Law

```text
NO COMPLETION CLAIMS WITHOUT FRESH VERIFICATION EVIDENCE
```

If you have not run the proving command **after your last edit** and inspected its output in this turn, you cannot claim or imply success.

## The Gate

Before stating any status, satisfaction, or completion (including paraphrases):

1. **Identify** the exact command or diff inspection that proves the claim.
2. **Run** it fresh and complete after the final edit.
3. **Read** the full output, exit code, and failure count.
4. **Verify** whether output actually confirms the claim; if not, report actual state with evidence.
5. **Quote** command, exit code, and verbatim summary lines alongside the claim.

## What Counts as Proof

| Claim | Required fresh evidence | Not sufficient |
|---|---|---|
| Tests pass | Test command exit 0 and 0 failures | Earlier run before last edit, "should pass" |
| Linter / types clean | Linter and typechecker exit 0 | Partial check, or lint used as proof of types/build |
| Build succeeds | Build command exit 0 | Passing lint or tests |
| Bug / regression fixed | Failing symptom reproduced or red-green verified, then passes | Code changed and assumed fixed |
| Subagent task done | VCS diff inspected plus fresh check output | Subagent's "success" report alone |
| Requirements met | Item-by-item check against scope and evidence | Passing tests alone |

## Red Flags — STOP and Verify

- Hedging or premature praise ("should", "probably", "seems to", "looks fixed", "Done!", "Perfect!")
- Relying on stale output from before your last edit, partial checks, confidence, fatigue, or "just this once"
- Treating linter output as proof of compilation/types, or trusting a subagent report without inspecting the diff
- Rephrasing a completion claim to dodge the rule: any wording implying success requires fresh evidence
