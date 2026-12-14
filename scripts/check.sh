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
  for target in codex antigravity; do
    error=$(bash scripts/render-agent.sh "$target" "$agent" 2>&1 >/dev/null) || fail "$error"
  done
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
