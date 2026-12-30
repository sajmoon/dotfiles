# Dotfiles

Config files shared across machines, symlinked into `$HOME` with
[rcm](https://github.com/thoughtbot/rcm).

## Setup

Install rcm, then from anywhere run:

```sh
RCRC=$HOME/.dotfiles/rcrc rcup
```

The `RCRC=` prefix is only needed on the first run, before `~/.rcrc` itself is
linked; after that a plain `rcup` works.

### Requirements

- **git 2.54 or newer.** `gitconfig` defines a global pre-commit hook in config
  (`[hook "gitleaks"]`), which git added in 2.54. Older git ignores it without
  a warning, so commits are not scanned. On Ubuntu, the distro git is too old:
  `sudo add-apt-repository ppa:git-core/ppa && sudo apt install git`.
- **[gitleaks](https://github.com/gitleaks/gitleaks)** (release binary into
  `~/.local/bin`). The hook (`config/git/gitleaks-pre-commit`) scans staged
  changes in every repo for secrets; the repo's own `.git/hooks` still run
  after it. Without gitleaks, commits only warn. Skip once with
  `SKIP_GITLEAKS=1`.
- **bubblewrap and socat** on Linux and WSL2: `sudo apt install bubblewrap socat`.
  Claude Code does not start without them (see "Claude Code sandbox"). macOS
  needs no package.
- **The link to the shared Claude Code settings.** `rcup` does not make it,
  because it needs `sudo`. **Without this link there is no sandbox, and Claude
  Code gives no warning.** Run this one time on each machine:

  Linux and WSL2:

  ```sh
  sudo mkdir -p /etc/claude-code && sudo ln -sfn "$HOME/.dotfiles/claude/managed-settings.json" /etc/claude-code/managed-settings.json
  ```

  macOS:

  ```sh
  sudo mkdir -p "/Library/Application Support/ClaudeCode" && sudo ln -sfn "$HOME/.dotfiles/claude/managed-settings.json" "/Library/Application Support/ClaudeCode/managed-settings.json"
  ```

  To check it, run `claude doctor`. The link is active if the output has the
  line "managed-settings.json is reached through a link". That line is only a
  note. No such line: the link is missing or dead. An agent cannot use `sudo`:
  give Simon the command.
- **`~/.claude/settings.json`** on each machine must have
  `{"sandbox": {"allowUnsandboxedCommands": false}}`. See "Claude Code settings".
- **zsh tools** in `~/.local/bin` (or brew on macOS). `zshrc` skips each one
  that is missing:
  - [fzf](https://github.com/junegunn/fzf) 0.48 or newer (release binary; the
    Ubuntu package is too old). Enables fzf-tab, Ctrl-R, Ctrl-T and Alt-C.
  - [starship](https://starship.rs) for the prompt.
  - [zoxide](https://github.com/ajeetdsouza/zoxide) for `z`.
- **For nvim:** Neovim 0.11 or newer (release tarball; the Ubuntu package is too
  old), and `go` 1.25 or newer on `PATH`, which builds cursortab.nvim. Sign in
  to Copilot one time with `:LspCopilotSignIn`.

## zsh

No framework. `zshrc` holds the shell settings; `zsh_plugins.txt` lists the
plugins, which [antidote](https://github.com/mattmc3/antidote) loads. The first
shell on a new machine clones antidote into `~/.antidote` and the plugins into
`~/.cache/antidote`. Update plugins with `antidote update`.

History: a line that starts with a space, or that looks like it holds a
secret (token prefixes, `*TOKEN=value`, `--password value`), is not saved,
and the shell prints a note. Values from 1Password (`$(op read op://...)`) are
saved as normal.

### Worktrees

`wt` (`zsh_worktree`) makes git worktrees in `~/worktrees/<repo>/<name>`,
outside the project, so that a sandboxed agent in the main copy cannot write in
them. `WT_BASE` sets the base folder. Older worktrees in `<repo>/.worktrees/`
work until you remove them. The top of the file describes all commands.

## Multiplexers: tmux and herdr

Both are in use; there is no decision yet on which one stays. Keep both
working, and keep shared shortcuts on the same key where possible. The prefix
is `ctrl+b` in both.

| | tmux | [herdr](https://herdr.dev) (TUI, not the desktop app) |
|---|---|---|
| Config | `tmux.conf` | `config/herdr/config.toml` |
| Reload | `prefix+r` | `herdr server reload-config` |
| Plugins | none | `config/herdr/plugins.txt` |
| Claude status | `claude/hooks/tmux-state.sh` | `herdr integration install claude` |
| Jump to the agent that needs you | `prefix+o` (`bin/tmux-claude-jump`) | `prefix+o` (built in) |
| Previous / next session or workspace | `prefix+(` / `prefix+)` (tmux default) | `prefix+(` / `prefix+)` |
| Previous / next window or tab | `prefix+p` / `prefix+n` (tmux default) | `prefix+p` / `prefix+n` (herdr default) |

### herdr plugins

herdr has no plugin list of its own, so `config/herdr/plugins.txt` holds one
`owner/repo ref` per line. `bin/herdr-plugins-sync` installs what is missing or
at another ref. Run it by hand, once per machine and after each change to the
list; `rcup` does not run it. It needs `jq`.

- Add or update: edit the list, then run `herdr-plugins-sync`. The ref is
  required, because plugins run unsandboxed as you: read the code first.
- Remove: delete the line, then `herdr plugin uninstall <id>`. The script only
  reports plugins that are not in the list.
- Do not use `herdr plugin update`: the list would no longer match.
- Plugin settings go in `config/herdr/plugins/config/<id>/config.toml`,
  keybindings in `config/herdr/config.toml`.
- Installed:
  [herdr-reviewr](https://github.com/persiyanov/herdr-reviewr),
  `prefix+f`, to review an agent's diff and send it comments;
  [herdr-annotate](https://github.com/plannotator/herdr-annotate),
  `prefix+a`, to do the same with the agent's last message.

`herdr update` refuses to run inside herdr. Detach first; the new server
version needs `herdr server stop`, which ends all pane processes.

## How it works

- A file `foo` in this repo is linked to `~/.foo`: `zshrc` → `~/.zshrc`,
  `claude/hooks/...` → `~/.claude/hooks/...`, `config/nvim/...` →
  `~/.config/nvim/...`, `config/opencode/...` → `~/.config/opencode/...`,
  `bin/...` → `~/.bin/...`.
- Linking is file-level: directories are created for real and each file inside
  is a symlink. After adding a file to the repo, re-run `rcup` to link it.
- To adopt an existing file from `$HOME` into the repo, use `mkrc ~/.somefile`.
- `lsrc` lists everything rcm manages; `EXCLUDES` in `rcrc` keeps docs like
  this one from being linked.

## Agent instruction files

- `GLOBAL_AGENTS.md` — instructions for ALL projects. Reaches each harness
  through `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`,
  `~/.config/opencode/AGENTS.md`, and `~/.pi/agent/AGENTS.md`. The latter
  three links are maintained by `hooks/post-up`, which rcup runs automatically.
- `AGENTS.md` — instructions for this repo only; `.claude/CLAUDE.md` symlinks
  to it so Claude Code reads it too.
- Gotcha: rcm's `EXCLUDES` matches basenames, so excluding the top-level
  `AGENTS.md` also excludes any nested file with that name — that's why the
  codex/opencode links live in the hook instead of being rcup-managed files.

## Claude Code settings

What is the same on all machines goes in this repo. The rest goes in a local
file that is not in the repo.

| | File | Contents |
|---|---|---|
| Shared | `claude/managed-settings.json`, through the link in "Requirements" | sandbox, permissions, own hooks, output style, attribution, plugins |
| Local | `~/.claude/settings.json` | theme, model, effort, `autoMode`, status line, hooks that other tools install |
| Local | `~/.claude/rules/this-machine.md` | facts about this machine, for agents |

- Claude Code combines the lists and the hooks of both settings files. For a
  single value, the shared file wins: no other file and no option can change it.
- A tool that only one machine has gets its entries in the local file, also its
  sandbox entries.
- `sandbox.allowUnsandboxedCommands` is the one shared value that must be in the
  local file. In the shared file, it makes Claude Code ignore the
  `excludedCommands` of projects.
- A change in the shared file is active at once in all sessions. Claude Code
  does not let an agent edit the live file: use another clone or a worktree.

## Claude Code sandbox

**Why.** A coding agent needs only its own project. A mistake, such as `rm -rf`
on a wrong path or a test on real files, must not reach other projects or
personal files. A secret that an agent reads goes to the model provider. The
sandbox protects against mistakes, not against an attack.

**Rules**

- An agent reads its project and the tool folders in `allowRead`, nothing else.
  Add a folder there only if a tool fails without it, and never a folder that
  holds a sign-in file.
- `gh`, `git fetch`, `git pull`, `git push`, `op run`, `npm run deploy`,
  `wrangler` and `orca` use a sign-in or a socket. Run them as plain commands,
  or they run in the sandbox without it. `claude/rules/sandbox.md` tells agents
  how; rcup links it into `~/.claude/rules/`.
- An agent needs one more folder: `claude --add-dir=<folder>`.
- An agent needs all folders: `claude --add-dir=/`. Then it can read, change and
  delete files everywhere, also most sign-in files. Closed stay `.env` files for
  the file tools and `cat` (not for programs), SSH and cloud keys, the folders
  in `denyRead`, and the shared settings file.
- The sandbox itself has no off switch in a session. To turn it off, remove the
  link.
- An exception for one project goes in the `.claude/settings.json` of that
  project, not here.
- Never put a command that can delete files in `excludedCommands`. A command that
  can change or delete live data, such as `wrangler`, also needs a rule in
  `permissions.ask` for each form. The rule is a help, not a protection:
  the app that starts Claude Code can answer the question by itself. For
  `npm run deploy` you see only the name: what runs is in `package.json`, and an
  agent can change that. This stops mistakes, not attacks.
- A tool needs its cache: allow the cache folder, not its parent. A parent can
  hold programs that run later outside the sandbox.
- An app or a test needs its `.env`: put its exact command, such as
  `npm run dev`, in `excludedCommands` of that project. The agent itself cannot
  read `.env`, `.envrc` and `.dev.vars` files; example files stay open.
- A command needs a value from 1Password: `op run`. `op read` is refused, because
  it prints the value.
- A bot reads other projects: list them in `additionalDirectories` in the
  untracked `.claude/settings.local.json` of the bot. Its folder must be a git
  repo. Repeat the `.env` rules for each project there.
- Push often. The sandbox does not protect the project itself or its `.git`.

**Limits.** Hooks, MCP servers and `excludedCommands` run outside the sandbox.
Shell commands can read `/tmp`. In a folder that you open with `--add-dir`, a
program can read `.env` files. `denyRead` closes the folders that hold local
sockets on Linux. A socket in another folder that is open for reads is open too.

## Agent skills

Skills are `<name>/SKILL.md` directories, and they live in one of two trees
depending on which harnesses can actually run them:

- `agents/skills/` — shared. Pi, Claude Code, Codex, and opencode all pick
  these up. Add one, run `rcup`, done. Keep them free of harness-specific tools.
- `claude/skills/` — Claude Code only, for skills that lean on its built-ins
  (`/code-review`, `/simplify`, the `Skill` tool, `run_in_background`).

`hooks/post-up` does the fan-out, because the two harnesses disagree about
symlinks. Codex ignores a skill whose `SKILL.md` is a symlink but happily
follows a symlinked directory, so the hook points `~/.agents/skills` (which
Codex and opencode both scan) at `agents/skills` wholesale, and `agents/skills`
is in `EXCLUDES` to keep rcup from file-linking it first. Claude Code reads
only `~/.claude/skills` and does follow symlinked files, so the hook mirrors
the shared tree in file by file, leaving room for the Claude-only skills rcup
 links into the same directory.

## Pi

Pi user configuration lives under `pi/agent/` and is linked into
`~/.pi/agent/`. Authentication, sessions, downloaded binaries, and extensions
installed by other tools remain machine-local and are not tracked here.

## OpenCode agents

- `config/opencode/agent/cheap-builder.md` — DeepSeek V4 Flash via OpenRouter
  for well-scoped implementation work.
- `config/opencode/agent/gpt-builder.md` — GPT for complex or high-risk
  implementation work.
- Use a primary agent to plan and review. Delegate implementation with
  `@cheap-builder` or `@gpt-builder`. OpenRouter and OpenAI credentials are
  configured separately with `/connect` and are not stored in this repo.
