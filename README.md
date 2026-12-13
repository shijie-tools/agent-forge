# agent-forge

Reusable, project-agnostic [Claude Code](https://code.claude.com/docs) subagents and skills for the user's projects. A generic agent knows *how* to work; each project supplies *what* its rules are (its `AGENTS.md` and its conventions skill), which the agent reads at run time.

The previous Antigravity-format contents are kept on the `legacy` branch.

## Contents

| Path | What it is |
|---|---|
| `agents/python-builder.md` | Implements one scoped Python change test-first and proves it with the project's checks |
| `agents/python-reviewer.md` | Read-only, two-stage review of a Python change (requirements and scope, then quality) |
| `hooks/block-git-writes.sh` | PreToolUse hook both agents install: blocks git write and history commands |
| `skills/python-house-style/` | The user's own Python rules (self-authored) |
| `skills/python-library-conventions/` | Packaging, public API, versions, output changes, golden tests, private git dependencies (self-authored) |
| `skills/` (the rest) | Vendored third-party skills, unmodified; see below |
| `scripts/install.sh` | Copies agents, skills and hooks into `~/.claude` (`--check` only compares) |
| `scripts/check.sh` | Repository checks: names, skill references, hook behaviour |

## Install

```bash
bash scripts/check.sh
bash scripts/install.sh          # copies into ~/.claude/{agents,skills,hooks}
bash scripts/install.sh --check  # confirms the installed copies match
```

Installing as plain user-level files, not as a Claude Code plugin, is deliberate: Claude Code ignores the `hooks` of agents that come from a plugin, and the git-write hook must run.

Skills installed in `~/.claude/skills` are also visible to the main agent in every project, not only to these subagents.

## Vendored skills

Copied unmodified at the commits pinned in `skills-lock.json`.

| Skill | Source | License |
|---|---|---|
| `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `receiving-code-review` | [obra/superpowers](https://github.com/obra/superpowers) | MIT, see `LICENSES/obra-superpowers-MIT.txt` |
| `uv`, `ruff` | [astral-sh/agent-plugins](https://github.com/astral-sh/agent-plugins) | Apache-2.0 or MIT; used under MIT, see `LICENSES/astral-sh-agent-plugins-MIT.txt` |
| `sharp-edges` | [trailofbits/skills](https://github.com/trailofbits/skills) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), © Trail of Bits |

`python-reviewer`'s review method is adapted from the review agents in [anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official) `pr-review-toolkit` (Apache-2.0).

## Using the agents in a project

The main agent talks with the user and plans. It hands each scoped task to `python-builder` with a brief that gives:
- the exact scope (files, behaviour);
- the acceptance criteria;
- the project's check command, unless its `AGENTS.md` names it;
- the project conventions skill to load.

Each agent's context starts clean and loads its skills for certain, so it stays on task and follows the rules. What costs tokens is the same work done twice, so the roles never overlap:

| Role | Does | Does not |
|---|---|---|
| Main agent | Plans with the user and writes the brief. Reviews the builder's **diff**. Runs the full gate **once** before committing, and commits after the user confirms | Reread the changed code from scratch |
| `python-builder` | Reads and changes the code test-first. Runs the tests and lint that cover the change. Reports a diff summary | Run the full gate; commit |
| `python-reviewer` | Reviews the **diff** against the requirements, only for high-risk changes (public API or output format, security-sensitive code, data migrations) | Reread whole files; run the full gate; commit |
| CI | Runs the full gate after a push | — |
