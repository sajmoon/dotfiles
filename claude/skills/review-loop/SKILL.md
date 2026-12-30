---
name: review-loop
description: Review a worker agent's finished change with the built-in reviewers, send real findings back to the same worker, and repeat until none remain. Used by orchestrator mode and tavla-dispatch after a worker reports done; not for reviewing your own edits (use /code-review for that).
argument-hint: "<worker agent name or id> <diff scope: branch, PR number or worktree path>"
---

# Review loop

A worker reported done. Review its change with reviewers that did not write it, and let the worker fix what they find. You coordinate; you do not fix the code yourself.

## 1. Review

Run these in parallel over the worker's diff (its branch, PR or worktree; never the main checkout's unrelated changes):
- built-in `/code-review` (default effort; high only for large or risky changes)
- built-in `/security-review`
- `codex-review`, best-effort: if it fails, note "codex review: skipped" and continue.

Give the reviewers the diff scope only, not the worker's own summary, so they are not anchored on its reasoning.

## 2. Verify

- Check each finding against the diff. Drop false positives and findings on code that the change did not touch.
- If a finding needs a decision that belongs to a human (scope, design, cost), do not send it to the worker: ask the human through the caller's channel (the chat in orchestrator mode, the ticket in tavla-dispatch).

## 3. Fix

- Send the real findings to the **same** worker with `SendMessage`, so it keeps its context. Each finding: file, line, problem, why it is real.
- When the worker reports again, go back to step 1 over the new diff.
- Stop when no real findings remain, or after 3 rounds. After 3 rounds, report the findings that are still open; do not continue.

## 4. Simplify

When no real findings remain, run `/simplify` once over the change, in the worker's worktree. Check its edits.

## 5. Result

Give the caller: rounds run, findings fixed, findings dropped as false positives (one line each), findings still open, and whether codex ran.
