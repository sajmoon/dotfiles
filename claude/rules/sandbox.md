# Claude Code sandbox

- Run `git fetch`, `git pull`, `git push`, `gh`, `op run`, `npm run deploy` and
  `npx wrangler` as one plain command per call: no pipe, `&&`, `;`, variable,
  `$(...)`, redirect or `git -C`. In other forms they run in the sandbox,
  without a sign-in.
- The command needs another folder: run `cd <folder>` as its own call first.
- `npm run deploy` and `wrangler` run on the live account, and often no question
  comes. Run a deploy, or a command that changes or deletes live data, only if
  Simon asked for it or said yes in the chat. If a question comes and the answer
  is no, stop. Do not try another form.
- Never put a secret value in a `wrangler` command. Simon sets secrets.
- If the error is about an SSH key, a host key or a sign-in, run the plain
  command before you report that you have no access.
- Use `gh --jq` in place of a pipe.
