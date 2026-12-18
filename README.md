# agent-forge

Reusable, project-agnostic subagents and skills for the user's projects, written for [Claude Code](https://code.claude.com/docs) and also installed for Codex and Antigravity. A generic agent knows *how* to work; each project supplies *what* its rules are (its `AGENTS.md` and its conventions skill), which the agent reads at run time.

The previous Antigravity-format contents are kept on the `legacy` branch.

## Contents

| Path | What it is |
|---|---|
| `agents/python-builder.md` | Implements one scoped Python change test-first and proves it with the project's checks |
| `agents/python-reviewer.md` | Read-only, two-stage review of a Python change (requirements and scope, then quality) |
| `agents/skill-author.md` | Authors, ports, audits and refines one scoped Agent Skill (`SKILL.md` package) and verifies its structure and trigger hygiene |
| `agents/typescript-builder.md` | Implements one scoped TypeScript and React front-end change test-first and proves it with the project's checks |
| `agents/typescript-reviewer.md` | Read-only, two-stage review of a front-end change (requirements and scope, then quality and front-end security) |
| `hooks/block-git-writes.sh` | PreToolUse hook every agent installs: blocks git write and history commands |
| `skills/code-simplifier/` | Explicit-invocation, language-agnostic code simplification and refactoring audit workflow (self-authored) |
| `skills/developing-test-first/` | Scoped RED-GREEN-REFACTOR test-first discipline (self-authored) |
| `skills/python-house-style/` | The user's own Python rules (self-authored) |
| `skills/python-library-conventions/` | Packaging, public API, versions, output changes, golden tests, private git dependencies (self-authored) |
| `skills/typescript-react-house-style/` | The user's own rules for TypeScript, React 19, Vite, Vitest with Testing Library, Biome, Tailwind 4 and npm (self-authored) |
| `skills/verification-before-completion/` | Fresh-evidence completion verification gate (self-authored) |
| `skills/` (the rest) | Vendored third-party skills, unmodified; see below |
| `scripts/install.sh` | Copies agents, skills and hooks into `~/.claude`, and agents and skills to Codex and Antigravity (`--check` only compares) |
| `scripts/render-agent.sh` | Renders one `agents/*.md` as a Codex or an Antigravity agent file; `install.sh` calls it |
| `scripts/check.sh` | Repository checks: names, skill references, rendering for the other tools, hook behaviour |

## Install

```bash
bash scripts/check.sh
bash scripts/install.sh          # copies into ~/.claude/{agents,skills,hooks}, and to Codex and Antigravity
bash scripts/install.sh --check  # confirms the installed copies match
```

Installing as plain user-level files, not as a Claude Code plugin, is deliberate: Claude Code ignores the `hooks` of agents that come from a plugin, and the git-write hook must run.

Skills installed in `~/.claude/skills` are also visible to the main agent in every project, not only to these subagents.

### Codex and Antigravity

`agents/*.md`, in Claude Code format, is the only source. `install.sh` renders each agent in the other tools' formats and skips a tool whose directory does not exist:

| Tool | Agents | Skills |
|---|---|---|
| Codex | `~/.codex/agents/<name>.toml` | `~/.agents/skills/` |
| Antigravity | `~/.gemini/config/agents/<name>.md` | `~/.agents/skills/` (shared with Codex) |

The body of an agent is the same in every tool. What the wrapper cannot carry over:

- **The git-write hook.** Neither tool scopes a hook to one agent, so there the rule against git writes is an instruction, not a hook.
- **Skill preloading.** `skills:` becomes a first-turn instruction to load those skills by name (in parallel when more than one).
- **The tool list** in Codex, which has none per agent: a Codex agent works in the sandbox and approval mode of the session that spawns it. In Antigravity, `tools:` maps to its own tool names (including `manage_task` alongside `run_command`) with `inheritMcp: false`.

## Vendored skills

Copied unmodified at the commits pinned in `skills-lock.json`.

| Skill | Source | License |
|---|---|---|
| `systematic-debugging`, `receiving-code-review`, `writing-skills` | [obra/superpowers](https://github.com/obra/superpowers) | MIT, see `LICENSES/obra-superpowers-MIT.txt` |
| `uv`, `ruff` | [astral-sh/agent-plugins](https://github.com/astral-sh/agent-plugins) | Apache-2.0 or MIT; used under MIT, see `LICENSES/astral-sh-agent-plugins-MIT.txt` |
| `vite`, `vitest` | [antfu/skills](https://github.com/antfu/skills) | MIT, see `LICENSES/antfu-skills-MIT.txt` |
| `sharp-edges` | [trailofbits/skills](https://github.com/trailofbits/skills) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), © Trail of Bits |

The reviewers' review method is adapted from the review agents in [anthropics/claude-plugins-official](https://github.com/anthropics/claude-plugins-official) `pr-review-toolkit` (Apache-2.0).

## Using the agents in a project

The main agent talks with the user and plans. It hands each scoped task to the builder for the stack (`python-builder`, or `typescript-builder` for a TypeScript and React front end) with a brief that gives:
- the exact scope (files, behaviour);
- the acceptance criteria;
- the project's check command, unless its `AGENTS.md` names it;
- the project conventions skill to load.

Each agent's context starts clean and loads its skills for certain, so it stays on task and follows the rules. What costs tokens is the same work done twice, so the roles never overlap:

| Role | Does | Does not |
|---|---|---|
| Main agent | Plans with the user and writes the brief. Reviews the builder's **diff**. Runs the full gate **once** before committing, and commits after the user confirms | Reread the changed code from scratch |
| Builder (`python-builder`, `typescript-builder`) | Reads and changes the code test-first. Runs the tests and lint that cover the change. Reports a diff summary | Run the full gate; commit |
| Reviewer (`python-reviewer`, `typescript-reviewer`) | Reviews the **diff** against the requirements, only for high-risk changes (public API or output format, security-sensitive code, data migrations, a new dependency) | Reread whole files; rerun linters, typecheckers or full/snapshot suites; commit |
| Skill author (`skill-author`) | Authors, ports, audits or refines one `SKILL.md` package inside the target directory, verifies its structure and trigger hygiene, and proposes subagent test scenarios | Spawn subagents; make network calls; run the full gate; commit |
| CI | Runs the full gate after a push | — |
