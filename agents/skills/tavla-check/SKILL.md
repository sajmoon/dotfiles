---
name: tavla-check
description: Check Tavla for tickets a human changed since the last check, and act on them - work, delegate to subagents, or ask back. Safety net for missed webhooks; run on a schedule (every 30 min to 2 h) or when asked "anything new in Tavla?". Triggers on "tavla check", "check tavla", "anything new in tavla".
argument-hint: "[project slug(s) to limit to]"
---

# Tavla check

Find what humans changed in Tavla since the last check, and handle it. Tavla's own agent rules (sent on connect) still apply and win over this skill (statuses may change: use the names the server gives); this skill only adds the loop.

## Nobody is at this terminal

This skill runs in a loop. No human reads the terminal. **All communication goes through Tavla**:
- A question, a decision to make, a proposal, a risk, a follow-up ("merge now?", "deploy?", "which layout?") → a comment on the ticket it belongs to, status `needs_human`. Each question stands alone (name tickets with title, not only #id).
- No ticket fits (repo-wide, process, a new idea) → create a `draft` ticket on the board of the thing most affected, and ask there.
- Blocked by a tool permission or an error you cannot fix → comment on the ticket what you tried and what you need, status `needs_human`.
- Subagent results (PR, CI, gaps, its questions) → make sure they are on the ticket. A subagent's open questions go to Tavla, not to the terminal.
- Answers come back as human comments in Tavla; the next run picks them up. Never wait for a reply in the terminal and never end a run with questions to the terminal.

## 1. Window

- State file: `~/.local/state/tavla-check/last-check` (one ISO time). Missing → use 24 h ago.
- Query from **last check minus 5 minutes** (overlap; taking a ticket stops double work).
- Note the start time of this run now; save it at the end.

## 2. Find relevant tickets

`list_tickets` with `changed_since`, open statuses only (not done, dropped), all pages. If arguments name projects, limit to them.

Relevant:
- **Human wrote last**: the last change or last comment is by a human (`updated_by.kind` or `last_comment.by.kind` is `user`). Skip tickets where an agent wrote last and that wait for a human (`needs_human`).
- **Ready, nobody holds it**: also call `list_tickets` with status `ready` and delegate `none` or `me` (no `changed_since`). An agent may have set it ready on a human's word.

Skip tickets another live session holds (`delegate` set, not stale), unless it is your own. Skip priority `low` unless a human's comment asks for it.

**Limit: at most 3 tickets per run.** Order: human wrote last first, then ready; inside each, priority high before normal, then oldest change first. Leave the rest for the next run and name them in the report.

Nothing relevant → go to step 5.

`gate.mjs` (next to this file) applies the same filter outside the model. Change both together.

## 3. Read before acting

For each relevant ticket:
- `get_ticket` (timeline: read what the human wrote since the agent's last comment).
- `get_project` once per project: the context doc says where the code is and its hard rules. Follow it.

## 4. Act

Code work runs unattended: nobody watches the run. A `ready` ticket with no open questions is an order: fix the problem or build the feature, end to end (worktree, tests, PR). Ask only what blocks you; do not ask for confirmation.

A ticket whose text limits the task sets the scope: do only that. Automatic tickets from a bridge (made by an agent like "Sentry", text starts "Automatic ticket from …" and "Please investigate") are investigate only: write the root cause, evidence and a proposed fix on the ticket, then `needs_human`. No code change, PR, merge or deploy until a human agrees on the ticket.

Decide per ticket:
- **Enough to act** → take it (`delegate: "me"`), do the work. Code work: in a git worktree of the repo the context doc names, never the main checkout. Big or parallel work → delegate to subagents (one per ticket, never more than the 3 picked tickets at once). When done → status `needs_human` with a comment: what changed, PR link.
- **Merged and deployed** (or merged, where the project does not deploy) → status `done` with an activity line (PR, version). Do not leave finished work in `needs_human`; that status means a human must act.
- **Still unclear** → comment the questions (each question stands alone; name tickets with title, not only #id), status `needs_human`.
- **Only information, nothing to do** → no write. Do not comment just to say "seen".
- Status `draft`: only a human moves it on. You may refine text or ask; do not start work unless the human's comment says so.

### Reuse the ticket's agent

A subagent that already worked on a ticket keeps its context: the files it read, its worktree and its reasoning. When a human answers, continue that agent; do not spawn a new one.

- Map file: `~/.local/state/tavla-check/agents.json`, `{"<ticket id>": {"agent": "<agent id>", "worktree": "<path or null>", "at": "<ISO time>"}}`. Missing → `{}`.
- **Spawn** for a ticket → write its entry right away.
- **Human answered** a ticket that has an entry → check that the agent still exists (`ListAgents`). If it does, `SendMessage` it: the human's new comment(s) verbatim, the ticket's current status, and an instruction to check that its worktree and branch still exist before it acts. Update `at`.
- **Agent gone** (new session, crash) or no entry → spawn a fresh agent. Tell it to read the full ticket timeline first: the ticket is the record. Write the new entry.
- Ticket goes `done` or `dropped` → delete its entry.
- Work you do yourself (no subagent) needs no entry.

Respect project rules and repo `CLAUDE.md`/`AGENTS.md` (tests, commit rules, no deploy unless allowed). Leave nothing you hold `in_progress` when the run ends.

## 5. Finish

- Save the run's start time to the state file (`mkdir -p` the folder). **If tickets were left over** because of the limit, save instead the `updated_at` of the oldest left-over "human wrote last" ticket, so the next run still finds it.
- Terminal output is a log, not a conversation: 3–6 lines, tickets seen, what you did per ticket (title + new status), tickets left for the next run (over the limit), anything that failed. No questions (they are in Tavla). If nothing: "Tavla: nothing new since <time>."

## Loop: wake only when there is work

A loop with a fixed timer (`/loop 15m /tavla-check`) runs the model on every tick, also when nothing changed. Each empty run reads the whole session context and makes it bigger. Use the gate in its place: it polls Tavla without the model and wakes the session only when this skill has work.

- `node gate.mjs`: one check. Exit 0 with one line per relevant ticket, 1 when there is nothing, 2 when Tavla failed.
- `node gate.mjs --watch`: polls every 2 min (`TAVLA_GATE_POLL` seconds) until there is work (exit 0), or until Tavla failed 5 times in a row (exit 2). The same set of tickets wakes it again only after an hour, so a ticket this skill leaves alone does not wake it every poll.
- Token: `TAVLA_TOKEN`, else `op read` of `TAVLA_TOKEN_REF` (default `op://Personal/Tavla/agent-token`). Never put the token on a command line.

How to loop:
1. Run this skill once.
2. At the end of each run, start `node <this skill's folder>/gate.mjs --watch` with Bash `run_in_background`. No cron, no ScheduleWakeup. Check first that no gate of this session still runs.
3. The gate exits and wakes the session. Exit 0 → run this skill, then step 2 again. Exit 2 → one log line with its message, then step 2 again; after 3 failed gates in a row, stop the loop and log the error: Tavla or the token is broken, so it cannot go on a ticket. A 401 (bad token) needs a human: stop at once.

