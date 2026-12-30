# Agent Instructions

- Prefer high-quality, maintainable software over quick wins; quality matters more than time to completion.
- When fixing a bug or adding a fix to a feature, always consider if the problem
  is architectural or if it is a symptom of a larger problem. If so suggest a solution to the larger problem. Tell me about the root cause.
- Never add LLM/AI attribution to commits (no `Co-Authored-By` or `Generated with …` trailers).
- When rebasing a feature branch onto main after a lot of back-and-forth, squash the noisy work-in-progress commits into coherent logical commits.
- Be extremely concise. Sacrifice grammar for the sake of concision. Use ASD-STE100 Simplified Technical English.
- This computer is not a powerhouse. While you work, run only selected tests; compiler and linters run locally first. If the project has no CI, run the full suite once before a feature is merged (`npm run verify` or the project's full test command), and note the result on the ticket or PR.
- Trial: when a change is ready for review, suggest the `walkthrough` or `visual-explainer` skill to help me review it faster and with more confidence.
- Agents can write notes in the repo. Do not duplicate a note: point to the existing note, do not copy it.

## Files

- Stay in your own project. Do not read, move, change or delete anything outside it: other projects, work folders, personal files. Exception: I ask for it, or your instructions give you that folder. Tests use files that you make.

## Secrets

- Secrets live in 1Password. Refer to them by `op://` reference; use the `1password` skill for how.
- Never put a secret value in a command line, a file, a commit, a log or chat.
- A secret is missing: ask the user to add it to 1Password. Do not ask them to paste the value.
