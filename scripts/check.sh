#!/usr/bin/env bash
# Repository checks, run before calling any change done:
#   1. every agent and skill has a frontmatter name equal to its file or directory name;
#   2. every skill an agent preloads (skills:) or names in its body ("`name` skill") exists here;
#   3. every agent renders as a Codex and as an Antigravity agent file;
#   4. the git-write hook blocks write commands and lets read-only ones through.
set -uo pipefail
cd "$(dirname "$0")/.."
failures=0
fail() { echo "FAIL: $*"; failures=$((failures + 1)); }

frontmatter_name() { awk 'NR > 1 && /^---$/ { exit } /^name:/ { sub(/^name:[[:space:]]*/, ""); print }' "$1"; }

for agent in agents/*.md; do
  [ "$(frontmatter_name "$agent")" = "$(basename "$agent" .md)" ] || fail "$agent: name does not match file"
done
for skill in skills/*/; do
  skill=${skill%/}
  [ -f "$skill/SKILL.md" ] || { fail "$skill: no SKILL.md"; continue; }
  [ "$(frontmatter_name "$skill/SKILL.md")" = "$(basename "$skill")" ] || fail "$skill: name does not match directory"
done

for agent in agents/*.md; do
  preloaded=$(awk 'NR > 1 && /^---$/ { exit } /^[a-z]/ { list = /^skills:/ } list && /^[[:space:]]+- / { sub(/^[[:space:]]+- /, ""); print }' "$agent")
  named=$(grep -oE '`[a-z0-9-]+` skill' "$agent" | sed -E 's/`([a-z0-9-]+)` skill/\1/')
  for skill in $preloaded $named; do
    [ -f "skills/$skill/SKILL.md" ] || fail "$agent: skill '$skill' is not in skills/"
  done
done

for agent in agents/*.md; do
  grep -q 'block-git-writes\.sh' "$agent" || fail "$agent: missing block-git-writes PreToolUse hook"
  grep -q 'Use Bash only' "$agent" && fail "$agent: body names Claude-only Bash tool instead of neutral shell wording"
  for target in codex antigravity; do
    rendered=$(bash scripts/render-agent.sh "$target" "$agent" 2>&1) || { fail "$rendered"; continue; }
    if [ "$target" = antigravity ]; then
      grep -q '^inheritMcp: false$' <<<"$rendered" || fail "$agent (antigravity): missing inheritMcp: false"
      grep -q '^tools:.*Bash' "$agent" && {
        grep -q '^  - run_command$' <<<"$rendered" || fail "$agent (antigravity): Bash did not map to run_command"
        grep -q '^  - manage_task$' <<<"$rendered" || fail "$agent (antigravity): Bash did not map to manage_task"
      }
    fi
  done
done

for multi_agent in agents/python-builder.md agents/typescript-builder.md agents/skill-author.md; do
  rendered_ag=$(bash scripts/render-agent.sh antigravity "$multi_agent" 2>/dev/null)
  grep -q 'load these skills in parallel in your first turn and follow them:' <<<"$rendered_ag" ||
    fail "$multi_agent (antigravity): multi-skill preload does not instruct parallel first-turn loading"
done

for reviewer in agents/python-reviewer.md agents/typescript-reviewer.md; do
  grep -qE '^tools:.*\b(Edit|Write)\b' "$reviewer" &&
    fail "$reviewer: read-only reviewer granted Edit or Write in source frontmatter"
  reviewer_ag=$(bash scripts/render-agent.sh antigravity "$reviewer" 2>/dev/null)
  grep -q 'load this skill and follow it:' <<<"$reviewer_ag" ||
    fail "$reviewer (antigravity): single-skill preload wording mismatch"
  grep -qE '^  - (edit_file|write_file)$' <<<"$reviewer_ag" &&
    fail "$reviewer (antigravity): read-only reviewer granted write tools"
done

hook=hooks/block-git-writes.sh
expect() { # expect <exit code> <bash command>
  local json code
  json=$(printf '{"tool_name":"Bash","tool_input":{"command":"%s"}}' "$2")
  bash "$hook" <<<"$json" 2>/dev/null
  code=$?
  [ "$code" = "$1" ] || fail "hook exited $code, expected $1, for: $2"
}
for cmd in 'git commit -m x' 'git add .' 'git push origin main' 'cd repo && git reset --hard' \
  'git -C sub checkout main' 'git --no-pager stash' 'uv run pytest; git clean -fd' 'git restore a.py' \
  'npx --no -- vitest run && git stash' 'npm run build; git add -A'; do
  expect 2 "$cmd"
done
for cmd in 'git status --short' 'git diff -- src/reset.py' 'git log --oneline -5' 'git show HEAD' \
  'uv run pytest' 'git -C sub diff' 'grep -n digit file.py' 'git log --grep commit' \
  'npx --no -- vitest run src/git/commit.test.ts' 'npx --no -- biome check src/reset.ts' 'npm run build'; do
  expect 0 "$cmd"
done

if [ "$failures" -eq 0 ]; then echo "check: all passed"; else echo "check: $failures failure(s)"; exit 1; fi
