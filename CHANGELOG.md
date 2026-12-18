# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.4.0] - 2026-12-18

### Changed

- `python-reviewer` and `typescript-reviewer` drop eager house-style skill preloading, keep high-frequency review criteria inline, load specialist skills only on strict triggers, forbid rerunning linters/typecheckers/full snapshot suites, combine initial `git status`/`diff --stat`/`diff` inspection into one command, and batch reproduction probes into a single command (keeping `model: inherit`).
- `python-house-style` and `typescript-react-house-style` recommend running edit-time inner-loop checks (`ruff check --fix && ruff format && mypy && pytest` / `biome check --write && tsc && vitest run`) as one chained command to reduce extra inference rounds.
- `verification-before-completion` is now a lean self-authored skill (`< 500` words, removed from `skills-lock.json`) retaining the Iron Law, 5-step gate, proof matrix and anti-rationalization red flags without repetitive prose; `developing-test-first` deduplicates its rationalization table into its red-flags checklist.

## [0.3.0] - 2026-12-18

### Added

- `code-simplifier` self-authored, language-agnostic skill for explicit-invocation code simplification and refactoring audits (cognitive-load principles, three-tier scope and structural confirmation gates, Two Hats discipline, and verification loop).

### Changed

- `python-builder`, `typescript-builder`, `python-reviewer` and `typescript-reviewer` now defer concrete toolchain commands and dependency-CLI rules to project rules or the `python-house-style` / `typescript-react-house-style` skills instead of duplicating them in agent bodies.
- `skill-author` now runs a dedicated `quality > cost > speed` tightening pass before verification (cutting boilerplate, tightening negative trigger boundaries and avoiding unnecessary read turns without weakening guardrails or verification).

## [0.2.0] - 2026-12-18

### Added

- `developing-test-first` self-authored skill enforcing `< 500`-word RED-GREEN-REFACTOR discipline (including pre-test stash/reference prohibition) with scoped inner-loop verification.
- Frontmatter schema, trigger-prefix (`Use when ...`), size-budget (`< 20,000` bytes per `SKILL.md`; `< 500` words for `developing-test-first`) and `skills-lock.json` sync checks in `scripts/check.sh`, plus retired-skill cleanup and drift detection in `scripts/install.sh`.

### Changed

- `python-builder`, `typescript-builder` and `skill-author` now use `developing-test-first`, cutting builder skill preload overhead and removing conflicting whole-suite and extra-reference overrides.
- `python-house-style` now scopes rules to new and changed code, distinguishes edit-time `ruff check --fix` + `ruff format` from read-only checks, and aligns type-boundary (`Any`/`cast`), `encoding="utf-8"`, `timeout` and untrusted-input rules with `python-reviewer`.
- `typescript-react-house-style` and `python-library-conventions` tighten frontmatter trigger descriptions, note checking `package.json` major versions against vendor `vite`/`vitest` skills, and drop offline-unusable external source URLs.
- `scripts/render-agent.sh` batches first-turn preloaded skill reads alongside initial project-rule and target-file reads in Codex and Antigravity to save an extra round-trip turn.

### Removed

- **Breaking:** Vendored `skill-creator` (and `LICENSES/anthropics-skills-Apache-2.0.txt`) and `test-driven-development` skills, eliminating the 33 KB `SKILL.md` compaction-truncation and trigger-collision overhead.

## [0.1.0] - 2026-12-18

### Added

- **Agents (`agents/`):**
  - `python-builder` and `python-reviewer` for test-first Python implementation and read-only, two-stage diff review.
  - `typescript-builder` and `typescript-reviewer` for test-first TypeScript and React front-end implementation and read-only, two-stage diff review (including front-end security checks).
  - `skill-author` for authoring, porting, auditing and refining Agent Skill (`SKILL.md`) packages with structure and trigger-hygiene verification.
- **Self-authored skills (`skills/`):**
  - `python-house-style` covering `uv`, `ruff`, `mypy`, `pytest`, error handling, tests, dependencies and git hygiene.
  - `python-library-conventions` covering `src` layout, `uv_build`, public APIs, SemVer, changelogs, deprecations, golden-file tests and private git dependencies.
  - `typescript-react-house-style` covering TypeScript, React 19, Vite, Vitest with Testing Library, Biome, Tailwind 4, browser security and npm.
- **Vendored skills (`skills/`, pinned in `skills-lock.json` with license texts in `LICENSES/`):**
  - `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `receiving-code-review` and `writing-skills` from `obra/superpowers`.
  - `skill-creator` from `anthropics/skills`.
  - `uv` and `ruff` from `astral-sh/agent-plugins`.
  - `vite` and `vitest` from `antfu/skills`.
  - `sharp-edges` from `trailofbits/skills`.
- **Hooks (`hooks/`):**
  - `block-git-writes.sh` `PreToolUse` hook installed by all agents to block git write and history-mutating commands in subagents while allowing read-only inspection.
- **Installation and verification scripts (`scripts/`):**
  - `install.sh` to install agents, skills and hooks into `~/.claude/` and rendered agents plus shared skills for Codex (`~/.codex/`, `~/.agents/skills/`) and Antigravity (`~/.gemini/config/`, `~/.agents/skills/`), with `--check` drift verification.
  - `render-agent.sh` to render Claude Code `agents/*.md` sources into Codex TOML and Antigravity Markdown (including parallel first-turn skill loading instructions, tool mapping with `manage_task` and `inheritMcp: false`).
  - `check.sh` to validate frontmatter names, resolvable skill references, cross-tool rendering invariants and git-write hook behaviour.
- **Documentation:**
  - `README.md` documenting repository contents, installation, cross-tool rendering differences, vendored skill provenance and role division.
  - `AGENTS.md` defining repository authoring, vendoring, commit and release rules.

[Unreleased]: https://github.com/shijie-tools/agent-forge/compare/v0.4.0...HEAD
[0.4.0]: https://github.com/shijie-tools/agent-forge/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/shijie-tools/agent-forge/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/shijie-tools/agent-forge/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/shijie-tools/agent-forge/releases/tag/v0.1.0
