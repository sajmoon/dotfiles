#!/bin/sh
# Claude Code hook: flag the tmux window that runs this session.
# Usage: tmux-state.sh stop|notify|clear
#
# Sets the window option @claude_state, which tmux.conf colours in the status
# line (stop = green, notify = red) and after-select-window clears. If you
# already look at the window, it flashes the pane once instead of setting a
# flag you would only clear by leaving the window and coming back.

set -eu

state="${1:-}"
pane="${TMUX_PANE:-}"

cat >/dev/null 2>&1 || true  # drain the hook's JSON input
[ -n "$pane" ] || exit 0
command -v tmux >/dev/null 2>&1 || exit 0

case "$state" in
  clear)
    tmux set-option -wu -t "$pane" @claude_state
    exit 0
    ;;
  stop) colour=colour22 ;;    # dark green
  notify) colour=colour52 ;;  # dark red
  *) exit 0 ;;
esac

visible=$(tmux display-message -p -t "$pane" '#{&&:#{window_active},#{session_attached}}')

if [ "$visible" = 1 ]; then
  # Flash: tint the pane for a moment, then go back to the global styles.
  tmux set-option -p -t "$pane" window-style "bg=$colour" \; \
       set-option -p -t "$pane" window-active-style "bg=$colour" \; \
       run-shell -b -d 0.3 "tmux set-option -pu -t '$pane' window-style \\; set-option -pu -t '$pane' window-active-style"
else
  tmux set-option -w -t "$pane" @claude_state "$state"
fi
