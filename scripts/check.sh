#!/usr/bin/env bash
# Repository checks, run before calling any change done:
#   1. every agent and skill has valid frontmatter, naming, description hygiene and size budget;
#   2. skills-lock.json entries match existing vendored skills;
#   3. every skill an agent preloads (skills:) or names in its body ("`name` skill") exists here;
#   4. every agent renders as a Codex and as an Antigravity agent file;
#   5. the git-write hook blocks write commands and lets read-only ones through.
set -uo pipefail
cd "$(dirname "$0")/.."
failures=0
fail() { echo "FAIL: $*"; failures=$((failures + 1)); }

frontmatter_name() { awk 'NR > 1 && /^---$/ { exit } /^name:/ { sub(/^name:[[:space:]]*/, ""); print }' "$1"; }
frontmatter_desc() {
  awk '
    NR == 1 && /^---$/ { in_fm = 1; next }
    in_fm && /^---$/ { exit }
    in_fm && /^description:/ {
      sub(/^description:[[:space:]]*/, "")
      gsub(/^"|"$/, "")
      if (length($0) > 0) { printf "%s", $0; cap = 0 } else { cap = 1 }
      next
    }
    in_fm && cap {
      if (/^[a-zA-Z0-9_-]+:/) { exit }
      sub(/^[[:space:]]+/, "")
      printf "%s%s", (printed ? " " : ""), $0
      printed = 1
    }
  ' "$1"
}

for agent in agents/*.md; do
  [ "$(frontmatter_name "$agent")" = "$(basename "$agent" .md)" ] || fail "$agent: name does not match file"
done

locked_skills=$(awk -F'"' '/^    "[a-z0-9-]+": \{$/ { print $2 }' skills-lock.json)
for locked in $locked_skills; do
  [ -f "skills/$locked/SKILL.md" ] || fail "skills-lock.json: '$locked' is missing from skills/"
done

for skill in skills/*/; do
  skill=${skill%/}
  sname=$(basename "$skill")
  md="$skill/SKILL.md"
  [ -f "$md" ] || { fail "$skill: no SKILL.md"; continue; }
  fm_name=$(frontmatter_name "$md")
  [ "$fm_name" = "$sname" ] || fail "$skill: name '$fm_name' does not match directory"
  [[ "$fm_name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] && [ "${#fm_name}" -le 64 ] ||
    fail "$skill: invalid skill name '$fm_name'"

  bad_keys=$(awk '
    NR == 1 && /^---$/ { in_fm = 1; next }
    in_fm && /^---$/ { exit }
    in_fm && /^[a-zA-Z0-9_-]+:/ {
      k = $0; sub(/:.*/, "", k)
      if (k !~ /^(name|description|license|allowed-tools|metadata|compatibility)$/) print k
    }
  ' "$md")
  [ -z "$bad_keys" ] || fail "$skill: unexpected frontmatter key(s): $bad_keys"

  desc=$(frontmatter_desc "$md")
  [ -n "$desc" ] || fail "$skill: empty description"
  [ "${#desc}" -le 1024 ] || fail "$skill: description exceeds 1024 chars (${#desc})"
  case $desc in *'<'*|*'>'*) fail "$skill: description contains angle brackets" ;; esac

  bytes=$(wc -c <"$md" | tr -d '[:space:]')
  [ "$bytes" -lt 20000 ] || fail "$skill: SKILL.md is $bytes bytes (limit 20000)"

  if ! grep -qx "$sname" <<<"$locked_skills"; then
    case $desc in
      "Use when "*) ;;
      *) fail "$skill: self-authored skill description must start with 'Use when '" ;;
    esac
  fi
done

for bootstrap_skill in developing-test-first verification-before-completion; do
  words=$(wc -w <"skills/$bootstrap_skill/SKILL.md" | tr -d '[:space:]')
  [ "$words" -lt 500 ] || fail "skills/$bootstrap_skill: $words words (bootstrap limit 500)"
done

for agent in agents/*.md; do
  preloaded=$(awk 'NR > 1 && /^---$/ { exit } /^[a-z]/ { list = /^skills:/ } list && /^[[:space:]]+- / { sub(/^[[:space:]]+- /, ""); print }' "$agent")
  named=$(grep -oE '`[a-z0-9-]+` skill' "$agent" | sed -E 's/`([a-z0-9-]+)` skill/\1/')
  for skill in $preloaded $named; do
    [ -f "skills/$skill/SKILL.md" ] || fail "$agent: skill '$skill' is not in skills/"
  done
done

for agent in agents/*.md; do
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

builder_ag=$(bash scripts/render-agent.sh antigravity agents/python-builder.md 2>/dev/null)
grep -q 'In your first turn, load these skills in parallel alongside your initial project-rule and target-file reads, and follow them:' <<<"$builder_ag" ||
  fail "python-builder (antigravity): multi-skill preload does not instruct batched first-turn loading"

for reviewer in python-reviewer typescript-reviewer; do
  reviewer_ag=$(bash scripts/render-agent.sh antigravity "agents/$reviewer.md" 2>/dev/null)
  grep -qE 'In your first turn, load th(is|ese) skill' <<<"$reviewer_ag" &&
    fail "$reviewer (antigravity): reviewer should not eagerly preload skills"
  grep -qE '^  - (edit_file|write_file)$' <<<"$reviewer_ag" &&
    fail "$reviewer (antigravity): read-only reviewer granted write tools"
done

single_fixture=$(mktemp)
trap 'rm -f "$single_fixture"' EXIT
cat >"$single_fixture" <<'EOF'
---
name: single-skill-fixture
description: Fixture verifying single-skill preload rendering.
tools: Read
model: inherit
skills:
  - python-house-style
---

Body.
EOF
single_ag=$(bash scripts/render-agent.sh antigravity "$single_fixture" 2>/dev/null)
grep -q 'In your first turn, load this skill in parallel alongside your initial project-rule and target-file reads, and follow it:' <<<"$single_ag" ||
  fail "render-agent.sh (antigravity): single-skill preload wording mismatch"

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
