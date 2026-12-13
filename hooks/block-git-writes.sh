#!/usr/bin/env bash
# PreToolUse hook for subagents: block git commands that write to the repository or its history.
# Claude Code passes the tool call as JSON on stdin; exit code 2 blocks the call and shows stderr
# to the agent. Only the main agent commits, after the user confirms.
#
# The JSON is matched as raw text (no jq on a stock Git Bash): "git", then any global options
# such as -C <dir> or --no-pager, then a write subcommand. Read-only commands such as
# git status, diff, log and show pass.
set -euo pipefail

payload=$(cat)
pattern='(^|[^[:alnum:]_./-])git([[:space:]]+(-C|-c|--git-dir|--work-tree|--namespace)[[:space:]]+[^[:space:]]+|[[:space:]]+--?[[:alpha:]][^[:space:]]*)*[[:space:]]+(add|am|apply|checkout|cherry-pick|clean|commit|merge|mv|pull|push|rebase|reset|restore|revert|rm|stash|switch|tag)([^[:alnum:]_-]|$)'

if grep -qE "$pattern" <<<"$payload"; then
  echo "Blocked: subagents never run git write or history commands (add, commit, push, reset," \
    "checkout, restore, stash, ...). Leave the working tree for the main agent and report." >&2
  exit 2
fi
exit 0
