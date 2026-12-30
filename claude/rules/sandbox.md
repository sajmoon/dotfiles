# Claude Code sandbox

- Run `git fetch`, `git pull`, `git push`, `gh` and `op run` as one plain
  command per call: no pipe, `&&`, `;`, variable, `$(...)` or `git -C`. In other
  forms they run in the sandbox, without a sign-in.
- If the error is about an SSH key, a host key or a sign-in, run the plain
  command before you report that you have no access.
- Use `gh --jq` in place of a pipe.
