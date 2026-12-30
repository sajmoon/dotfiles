#!/bin/sh
# PreToolUse (Bash): before a merge (gh pr merge, git merge), remind to run the full test suite.
# Never runs tests, never blocks: it only prints a reminder (to the user and to Claude).
# Why: GitHub Actions CI is off to save cost (2026-12-16), so the full suite runs locally.
cmd=$(jq -r '.tool_input.command // empty')
# Real merges only: not git merge-base, git merge --abort/--quit/--continue.
printf '%s\n' "$cmd" | grep -Eq '(gh pr merge|git( -C [^ ]+)? merge)( |$)' || exit 0
printf '%s\n' "$cmd" | grep -Eq 'git( -C [^ ]+)? merge --(abort|quit|continue)' && exit 0
msg='Did you run all the test suite? (npm run verify in the project folder; CI is off)'
jq -n --arg m "$msg" '{systemMessage: $m, hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: $m}}'
