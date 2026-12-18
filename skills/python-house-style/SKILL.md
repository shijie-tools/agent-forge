---
name: python-house-style
description: Use when writing, editing, testing or reviewing Python code in any of the user's projects. Covers the user's house rules for uv, ruff, mypy, pytest, line layout, comments, errors, tests, dependencies and git. A project's own AGENTS.md or conventions skill overrides it where they conflict.
---

# Python House Style

These are the user's own rules for every Python project. For how the tools work, use the vendor skills (`uv`, `ruff`); where they conflict with these rules, these win.

**Precedence:** the project's `AGENTS.md` / `CLAUDE.md` / `GEMINI.md` > the project's conventions skill > this skill > vendor skills.

## Toolchain

| Job | Tool | Command |
|---|---|---|
| Environment, dependencies, running | uv | `uv sync`, `uv run <command>` |
| Lint | ruff | `uv run ruff check .` |
| Format | ruff | `uv run ruff format .` (check with `--check`) |
| Types | mypy | `uv run mypy` |
| Tests | pytest | `uv run pytest` |

- Never use pip, pipx, poetry or a bare `python` for project code; go through `uv run`.
- **Dependencies need the user's approval.** Never run `uv add`, `uv pip install` or `uvx <tool>` on your own, not even for a dev tool. If a task seems to need a package, stop and say which one and why.
- Fix lint by changing the code. Where a rule must be silenced:
  - silence one rule on one line, with the reason: `# noqa: S310  # URL is a constant`;
  - same for types: `# type: ignore[arg-type]` plus the reason;
  - never a bare `noqa` or `type: ignore`, and never a file-wide disable.
- Use the Python version the project pins, and modern syntax: `X | None`, built-in generics, f-strings.

## Line layout

- Line length is 100, with E501 on.
- **One-line rule:** if a signature, call or literal fits in 100 columns, write it on one line with no trailing comma.
  - Add a trailing comma only when you want one item per line on purpose: ruff's magic trailing comma then keeps it split.
  - Never set `skip-magic-trailing-comma`.
- Keep functions under the project's complexity limit by extracting named helpers, not by silencing C901.

## Code

- Build only the scoped change. No speculative abstractions, options, hooks or extension points for later phases.
- Plain functions unless there is state to keep; private helpers start with `_`.
- Compile regexes once, as module constants, with a comment showing what real text they match.
- No `print` in library or app code (ruff T20); use the project's logging.

## Comments and docstrings

- A comment says *why*, or what the real-world input looks like. It never repeats what the next line does. Write plain English in full sentences.
- Public functions and classes get a docstring: a one-line summary, then details only if needed.
- No commented-out code. No TODO without the condition that resolves it.

## Errors

- Catch the specific exception you expect. A bare `except` or `except Exception` (ruff BLE) needs a stated reason and must re-raise or report.
- No silent fallbacks. Returning a default on failure must be deliberate, commented and tested.
- Error messages name the input that failed.

## Tests

- Name a test after the behaviour it checks: `test_<unit>_<does what>_<when>`. One behaviour per test.
- Assert on outputs and observable effects, not on internals.
- Use small inline snippets of real-world input. Keep large fixtures as files under `tests/`.
- Work in `tmp_path` for files. Never write into the repository or home directory. No network in tests.
- A bug fix comes with a test that fails without the fix.

## Done means verified, at the right layer

Every claim of "works" or "passes" quotes fresh exit codes and summary lines; "should pass" is not evidence. Check in layers so nothing runs twice:

| When | What | Who |
|---|---|---|
| While working | The tests that cover the change, plus lint and format on the changed files (`uv run ruff format <files>` when editing, `ruff format --check <files>` when read-only). Use quiet output (`uv run pytest -q <tests>`, `uv run ruff check <files>`) | Whoever writes the code |
| Before a commit | The project's full gate, **once**: the command its `AGENTS.md` names, otherwise the four commands in the toolchain table | Whoever commits |
| After a push | CI runs the full gate again | CI |

Reviewing a change means reading its diff, and the code around a hunk only where the hunk depends on it, not the whole files again.

## Git and outward actions

- Subagents never run git write or history commands. The main agent commits only after the user confirms.
- Commit messages follow Conventional Commits, `type(scope): summary`, and carry no AI attribution: no `Co-Authored-By: Claude`, no "Generated with" lines.
- Never put secrets, tokens or credentials in code, tests, logs or commits.
