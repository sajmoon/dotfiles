#!/bin/sh
# Stop hook for ticket worker agents (claude/agents/tavla-worker.md).
# Blocks the agent from stopping once if its last message has no
# "## Ticket report" (format: agents/skills/ticket-work/SKILL.md).
# Input: SubagentStop JSON on stdin (stop_hook_active, last_assistant_message).
# Exit 2 sends stderr back to the agent; exit 0 lets it stop.
input=$(cat)

# Second stop after a block: let it go, so a confused agent cannot loop.
if [ "$(printf '%s' "$input" | jq -r '.stop_hook_active // false')" = "true" ]; then
  exit 0
fi

if printf '%s' "$input" | jq -r '.last_assistant_message // ""' | grep -q '^## Ticket report'; then
  exit 0
fi

echo "You have not finished: post the final report on the ticket, then end with the same report as your last message. Use the format in the ticket-work skill, section 5 (starts with '## Ticket report')." >&2
exit 2
