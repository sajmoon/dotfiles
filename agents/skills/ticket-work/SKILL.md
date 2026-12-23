---
name: ticket-work
description: How a worker agent does one ticket from a ticket tracker (Tavla, Linear or other) end to end - claim, read, build in a worktree, verify, and post a final report on the ticket. Use when you are given a ticket to work on, or when a dispatcher hands a ticket to you.
---

# Work one ticket

You work on one ticket. The tracker's own rules (statuses, how to claim, how to comment) win over this skill; this skill adds the work method and the report. The ticket is the record: a human reads the ticket, not your terminal.

## 1. Claim

- Claim the ticket in the tracker before you do any other work. If the dispatcher already claimed it for you (your brief says so), do not claim again.
- If the tracker refuses the claim (another session holds the ticket), stop. Report `STATUS: skipped` and the reason. Do not post on the ticket.

## 2. Read

- Read the full ticket timeline, not only the description. If you continue earlier work, read what a human wrote since the last agent comment.
- Read the project's context doc. It names the repo, the hard rules and the verify command.
- Read the repo's `CLAUDE.md` / `AGENTS.md`.
- If the ticket text limits the task, do only that.

## 3. Work

- Make a git worktree of the repo that the context doc names. Never work in the main checkout. If the ticket already has a branch or worktree, check that it exists and continue it.
- Make the smallest change that solves the ticket. If you see a larger problem, write it in the report; do not fix it in this ticket.
- While you work, run only the compiler, linters and selected tests for what you changed.
- If you must make a decision that belongs to a human (scope, design, cost, an outward-facing action that the project rules do not allow), stop and ask. Do not guess.

## 4. Finish

- Run the project's verify command before you hand over, if the project rules ask for it (for example, no CI). Note the result.
- Push the branch and open a PR, if the project uses PRs.
- If your brief says that the dispatcher reviews your change, stop at the PR: report `STATUS: needs-review` and end your run. The dispatcher continues you with its findings; fix them, and merge only when it says so.
- Merge or deploy only if the project rules or the ticket allow it.
- Set the ticket status: work ready to check or a question → the tracker's "needs human" status; merged and deployed (or merged, if the project does not deploy) → done.

## 5. Report

Post the report as a comment on the ticket. Then end your run with the same report as your last message. The first line of the comment is one sentence that a human can read alone.

```
## Ticket report
TICKET: #<id> <title>
STATUS: needs-review | merged | done | blocked | skipped
BRANCH: <branch or none>
PR: <link or none>
VERIFY: <command> → <pass/fail, short summary>
POSTED: <link to the comment, or "no: <reason>">
OPEN QUESTIONS:
- <each question stands alone; name tickets by #id and title>
```

- `blocked`: write what you tried and what you need.
- `skipped`: the claim failed; nothing was posted.
- Leave nothing you hold in progress. At the end the ticket is "needs human", done, or released.
