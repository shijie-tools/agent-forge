#!/usr/bin/env bash
# Install this repository's agents, skills and hooks into ~/.claude, where Claude Code loads them
# for every project. With --check, change nothing and list the installed copies that differ.
# Only the names this repository owns are replaced; other files in ~/.claude are left alone.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
dest="$HOME/.claude"
check=false
[ "${1:-}" = --check ] && check=true
differences=0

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

for agent in "$repo"/agents/*.md; do install_item "$agent" "$dest/agents/$(basename "$agent")"; done
for skill in "$repo"/skills/*/; do skill=${skill%/}; install_item "$skill" "$dest/skills/$(basename "$skill")"; done
for hook in "$repo"/hooks/*; do install_item "$hook" "$dest/hooks/$(basename "$hook")"; done

if $check; then
  [ "$differences" -eq 0 ] && echo "install --check: installed copies match" || exit 1
fi
