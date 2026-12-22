---
name: 1password
description: Use secrets (API keys, tokens, passwords) through the 1Password CLI `op` and op:// secret references. Use when a command, script, test or config needs a secret, or when the user asks to store, find or use one. Triggers on "secret", "API key", "token", "password", "credentials", ".env", "1Password", "op".
---

# 1Password secrets

Secrets live in 1Password. Refer to them by secret reference:
`op://<vault>/<item>/<field>`. A reference is not a secret: it is safe in
commands, files, commits and chat. A value is a secret.

## Find a reference

```sh
op item list --vault <vault>
op item get <item> --format json | jq '.fields[] | {label, reference}'
```

The `jq` filter keeps values out of the output. Never run `op item get` without
it, and never use `--reveal`.

## Use a secret

- One value for one command:
  `TOKEN="$(op read op://Private/Slack/token)" <cmd>`.
  Use `op read` only inside `$(...)`. Alone, it prints the value into the
  transcript.
- Several values for a command: put references in an env file, then
  `op run --env-file .env -- <cmd>`. The env file holds only references, so it
  can be committed. `op run` hides secret values in the command's output.
- A config file that must hold real values: keep a template with references
  (`{{ op://... }}`) and write the file with `op inject -i <template> -o <file>`.
  Never commit the output; add it to `.gitignore`.

## Rules

- Never write a high secret value in a command line, a file, a commit, a log
  or chat. A low secret may sit in a gitignored `.env`, written from 1Password
  with `op inject`. The global agent instructions ("Secrets") define high and
  low.
- A secret is not in 1Password: ask the user to add it and tell you the item
  name. Do not ask them to paste the value.
- `op` asks the user to unlock 1Password. If it fails because 1Password is
  locked or not signed in, stop and ask the user; do not work around it.
- Found a secret value in a file or in history: tell the user, so they can
  rotate it. Do not copy it anywhere.
