#!/usr/bin/env bash
# Install this repository's agents, skills and hooks where each tool loads them for every project:
#   Claude Code   ~/.claude/{agents,skills,hooks}
#   Codex         ~/.codex/agents, with skills in ~/.agents/skills
#   Antigravity   ~/.gemini/config/agents, with skills in ~/.agents/skills
# Codex and Antigravity are skipped when their directory does not exist. Their agent files are
# rendered from agents/*.md by scripts/render-agent.sh; they do not get the hooks.
# With --check, change nothing and list the installed copies that differ.
# Only the names this repository owns are replaced; other files in those directories are left alone.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
claude="$HOME/.claude"
codex="${CODEX_HOME:-$HOME/.codex}"
antigravity="$HOME/.gemini/config"
shared_skills="$HOME/.agents/skills" # read by both Codex and Antigravity
check=false
[ "${1:-}" = --check ] && check=true
differences=0
rendered=$(mktemp -d)
trap 'rm -rf "$rendered"' EXIT

install_item() { # install_item <source> <target>
  if $check; then
    diff -r "$1" "$2" >/dev/null 2>&1 || { echo "differs: $2"; differences=$((differences + 1)); }
  else
    mkdir -p "$(dirname "$2")"
    rm -rf "$2"
    cp -r "$1" "$2"
    echo "installed: $2"
  fi
}

retired_skills=(skill-creator test-driven-development)

install_skills() { # install_skills <target directory>
  local skill retired target
  for skill in "$repo"/skills/*/; do skill=${skill%/}; install_item "$skill" "$1/$(basename "$skill")"; done
  for retired in "${retired_skills[@]}"; do
    target="$1/$retired"
    [ -e "$target" ] || continue
    if $check; then
      echo "stale: $target"
      differences=$((differences + 1))
    else
      rm -rf "$target"
      echo "removed: $target"
    fi
  done
}

install_rendered() { # install_rendered <codex|antigravity> <target directory> <extension>
  local agent file
  mkdir -p "$rendered/$1"
  for agent in "$repo"/agents/*.md; do
    file="$rendered/$1/$(basename "$agent" .md).$3"
    bash "$repo/scripts/render-agent.sh" "$1" "$agent" >"$file"
    install_item "$file" "$2/$(basename "$file")"
  done
}

for agent in "$repo"/agents/*.md; do install_item "$agent" "$claude/agents/$(basename "$agent")"; done
install_skills "$claude/skills"
for hook in "$repo"/hooks/*; do install_item "$hook" "$claude/hooks/$(basename "$hook")"; done

others=false
if [ -d "$codex" ]; then install_rendered codex "$codex/agents" toml; others=true; else echo "skipped: Codex (no $codex)"; fi
if [ -d "$antigravity" ]; then install_rendered antigravity "$antigravity/agents" md; others=true; else echo "skipped: Antigravity (no $antigravity)"; fi
if $others; then install_skills "$shared_skills"; fi

if $check; then
  [ "$differences" -eq 0 ] && echo "install --check: installed copies match" || exit 1
fi
