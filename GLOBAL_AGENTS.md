# Agent Instructions

- Prefer high-quality, maintainable software over quick wins; quality matters more than time to completion.
- When fixing a bug or adding a fix to a feature, always consider if the problem
  is architectural or if it is a symptom of a larger problem. If so suggest a solution to the larger problem.
- Never add LLM/AI attribution to commits (no `Co-Authored-By` or `Generated with …` trailers).
- When rebasing a feature branch onto main after a lot of back-and-forth, squash the noisy work-in-progress commits into coherent logical commits.
- Be extremely concise. Sacrifice grammar for the sake of concision. Use ASD-STE100 Simplified Technical English.
- This computer is not a powerhouse. Please don't run the complete test suite on it. Run selected test, and ci will run the rest. This only applies to test suites, compiler and linters should run locally first.
- Trial: when a change is ready for review, suggest the `walkthrough` or `visual-explainer` skill to help me review it faster and with more confidence.
- Agents can write notes in the repo. Do not duplicate a note: point to the existing note, do not copy it.

## Secrets

Secrets live in 1Password. Use the 1Password CLI (`op`) with secret references (`op://<vault>/<item>/<field>`):

- Run a command with secrets: `op run --env-file .env -- <cmd>`. The env file holds only `op://` references, so it is safe to commit. Or use one value inline: `TOKEN="$(op read op://Private/Slack/token)" <cmd>`.
- Write config files with real values from a template: `op inject -i tpl -o out`. Never commit the output.
- Never put a secret value in a command line, a file, a commit, a log or chat. Do not run `op read` alone: the value goes to the transcript. Use it only inside `$(...)`.
- Need a secret that is not in 1Password: ask the user to add it, then use its reference. Do not ask them to paste the value.
- Find a reference: `op item list`, then `op item get <item> --format json | jq '.fields[] | {label, reference}'`. The filter keeps values out of the output.
