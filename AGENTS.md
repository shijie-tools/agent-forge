# agent-forge Rules

Authoring rules for this repository: the single source of the user's reusable, project-agnostic subagents, skills and hooks. They are written for Claude Code and installed into `~/.claude/`; the agents and skills are also installed for Codex and Antigravity (see README). All are used from every project.

## Rules

- **Project-agnostic only.** Never write in a repository name, path, stack or check command that belongs to one project. Project specifics live in that project's `AGENTS.md` and its conventions skill, which the agents read at run time.
- **Reuse before writing.** Before writing a new skill, look for a maintained one from the tool's vendor or a reputable source. Self-author only what is missing.
- **Vendored skills:**
  - Third-party skills are copied in unmodified, and only when an agent here uses them.
  - Record each one's source repository, path, commit and license in `skills-lock.json`, and keep any license text the license requires in `LICENSES/`.
  - To update one, fetch it again at a newer commit and review the diff for content and supply-chain risks: hidden command execution, network calls, reads of secrets, instruction overrides.
  - Never hand-edit a vendored file.
  - Never take upstream hooks, auto-run scripts, or LSP or MCP configs.
- **Agents:**
  - Every agent lists its `tools:` explicitly with least privilege, and installs the `block-git-writes` PreToolUse hook.
  - It states when to stop and report instead of guessing, and it ends with a fixed return format.
  - It preloads at most the few skills it always needs (`skills:`) and names the others in its body as "`name` skill" so they load on demand.
  - Never copy skill text into an agent.
  - `agents/*.md`, in Claude Code format, is the only source. The Codex and Antigravity agent files are rendered from it when installing (`scripts/render-agent.sh`): never write or commit one by hand, and keep an agent's body true in every tool.
- **No duplicated work across roles.** Agents and skills must keep the division in the README: the builder runs only the checks that cover its change, the reviewer reads only the diff, and the full gate runs once, before a commit.
- **Resolvable references:** every skill an agent preloads or names must exist under `skills/`.
- **Edit here first,** then run `bash scripts/install.sh`. The installed copies must stay identical: `bash scripts/install.sh --check`.
- **No secrets.** Never commit secrets, tokens or credentials.
- **Commits:** follow Conventional Commits and carry no AI attribution lines.
- **Versioning and changelog:**
  - Follow [SemVer](https://semver.org/) (`0.y.z` while settling; annotated git tags `vX.Y.Z`) and [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) in `CHANGELOG.md`.
  - Record user-facing changes under `## [Unreleased]` (`Added`, `Changed`, `Deprecated`, `Removed`, `Fixed`, `Security`).
  - Cut a release in a dedicated commit (`chore(release): vX.Y.Z`) that moves `Unreleased` entries into `## [X.Y.Z] - YYYY-MM-DD`, updates the compare links, and is tagged with `git tag -a vX.Y.Z -m "vX.Y.Z"`. Never move or re-tag a pushed tag.

## Before calling a change done

```bash
bash scripts/check.sh            # names, skill references, rendering, git-write hook behaviour
bash scripts/install.sh --check  # after installing: installed copies match this repository
```
