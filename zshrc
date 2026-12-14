# zshrc — managed by rcm (~/.zshrc -> ~/.dotfiles/zshrc)

# PATH: dotfile-managed and user-local bins (fzf, zoxide, starship, language
# toolchains). First, so everything below finds them. -U drops duplicates.
typeset -U path
export PATH="$HOME/.bin:$HOME/.local/bin:$HOME/bin:$PATH"

: ${PAGER:=less} ${LESS:=-R}
export PAGER LESS

# ── History ────────────────────────────────────────────────────────
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=10000
setopt extended_history       # save timestamps
setopt hist_expire_dups_first # drop duplicates first when the file is full
setopt hist_ignore_dups       # skip a command that repeats the previous one
setopt hist_ignore_space      # skip commands that start with a space (secrets)
setopt hist_verify            # show !! expansions before running them
setopt share_history          # share history between open shells

# History filter: do not save a line that looks like it holds a secret, and
# say so when a line is not saved. zsh runs this hook before it saves each
# line; return 1 means "do not save" (Up-arrow still gets it once).
# Values from 1Password (`$(op read op://...)`, `op://` refs) are not secrets.
__zshrc_hist_token='(^|[^[:alnum:]_])(xox[abpr]-[[:alnum:]-]{10,}|gh[pousr]_[[:alnum:]]{20,}|github_pat_[[:alnum:]_]{20,}|glpat-[[:alnum:]_-]{20,}|AKIA[0-9A-Z]{16}|sk-[[:alnum:]_-]{20,}|ops_[[:alnum:]_-]{20,})|-----BEGIN [A-Z ]*PRIVATE KEY|[Bb]earer +[[:alnum:]._~+/-]{20,}'
# Matched against the lowercased line: NAME=value and --flag value, where the
# value is literal (not $VAR, not $(...)).
__zshrc_hist_assign='[[:alnum:]_]*(token|secret|password|passwd|api_?key)[[:alnum:]_]*=["'\'']?[^$"'\''[:space:]]|--(token|secret|password|passwd|api-key)[= ]+["'\'']?[^$"'\''[:space:]-]'
__zshrc_hist_filter() {
  emulate -L zsh -o extended_glob
  local line=${1%$'\n'}
  if [[ $line == ' '* ]]; then
    print -u2 -P '%F{8}history: not saved (leading space)%f'
    return 0                  # hist_ignore_space drops it
  fi
  line=${line//op:\/\/[^[:space:]\"\']#/}
  if [[ $line =~ $__zshrc_hist_token || ${(L)line} =~ $__zshrc_hist_assign ]]; then
    print -u2 -P '%F{8}history: not saved (looks like a secret)%f'
    return 1
  fi
  return 0
}
autoload -Uz add-zsh-hook
add-zsh-hook zshaddhistory __zshrc_hist_filter

# ── Shell options ──────────────────────────────────────────────────
setopt auto_cd                # `..` or a bare directory name cds into it
setopt auto_pushd pushd_ignore_dups pushd_minus
setopt interactive_comments
setopt complete_in_word always_to_end
unsetopt flow_control         # free Ctrl-S / Ctrl-Q

# ── Key bindings (emacs mode) ──────────────────────────────────────
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search \
  edit-command-line url-quote-magic bracketed-paste-magic
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N edit-command-line
zle -N self-insert url-quote-magic          # escape ? and & in typed URLs
zle -N bracketed-paste bracketed-paste-magic # same for pasted URLs

# Up/Down: walk history entries that start with what is already typed.
# Each key has a normal and an application-mode code.
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search
bindkey '^[[H' beginning-of-line             # Home
bindkey '^[OH' beginning-of-line
bindkey '^[[1~' beginning-of-line
bindkey '^[[F' end-of-line                   # End
bindkey '^[OF' end-of-line
bindkey '^[[4~' end-of-line
bindkey '^[[3~' delete-char                  # Delete
bindkey '^[[3;5~' kill-word                  # Ctrl-Delete
bindkey '^[[1;5C' forward-word               # Ctrl-Right
bindkey '^[[1;5D' backward-word              # Ctrl-Left
bindkey '^[[Z' reverse-menu-complete         # Shift-Tab
bindkey '^X^E' edit-command-line             # edit the command line in $EDITOR

# ── Colours ────────────────────────────────────────────────────────
command -v dircolors >/dev/null && eval "$(dircolors -b)"
if ls --color=auto -d . >/dev/null 2>&1; then
  alias ls='ls --color=auto'                 # GNU ls
else
  export CLICOLOR=1                          # BSD/macOS ls
fi
alias grep='grep --color=auto'

# ── Completion ─────────────────────────────────────────────────────
autoload -Uz compinit && compinit
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' special-dirs true
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path "$HOME/.cache/zsh"
zstyle ':completion:*:descriptions' format '[%d]'  # fzf-tab shows these as groups
zstyle ':completion:*:git-checkout:*' sort false   # keep git's branch order

__zshrc_has_fzf() { command -v fzf >/dev/null }        # zsh_plugins.txt uses this
if __zshrc_has_fzf; then
  # fzf-tab draws the menu; zsh's own menu would hide the common prefix.
  zstyle ':completion:*' menu no
  zstyle ':fzf-tab:complete:(cd|z):*' fzf-preview 'ls -1 --color=always -- $realpath 2>/dev/null || ls -1 -- $realpath'
  zstyle ':fzf-tab:*' switch-group '<' '>'
  # Ctrl-R history, Ctrl-T file path, Alt-C cd. Needs fzf 0.48+; older fzf
  # prints nothing here. Before the plugins, so fzf-tab takes Tab from it.
  source <(fzf --zsh 2>/dev/null)
else
  zstyle ':completion:*' menu select
fi

# ── Plugins (antidote) ─────────────────────────────────────────────
# The list is ~/.zsh_plugins.txt (zsh_plugins.txt in dotfiles). antidote clones
# missing plugins on first start and rebuilds ~/.zsh_plugins.zsh when the list
# changes.
[[ -d "$HOME/.antidote" ]] ||
  git clone --quiet --depth=1 https://github.com/mattmc3/antidote.git "$HOME/.antidote"
source "$HOME/.antidote/antidote.zsh"
antidote load

# ── Tools ──────────────────────────────────────────────────────────

# Editor: always Neovim. Alias vi/vim so muscle memory never opens the
# stock vi/vim, and point EDITOR/VISUAL at it for git, fc, Ctrl-X Ctrl-E, etc.
if command -v nvim >/dev/null 2>&1; then
  alias vi=nvim
  alias vim=nvim
  export EDITOR=nvim
  export VISUAL=nvim
fi

# Git worktree helpers — `wt` (from dotfiles). Needs compinit (above) for its
# `compdef`.
[ -f "$HOME/.zsh_worktree" ] && source "$HOME/.zsh_worktree"

# zoxide — `z <dir>` jump to frecent directories, `zi` to pick with fzf
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# Terminal title: the directory while idle, the command while it runs.
__zshrc_title_idle() { print -Pn '\e]2;%~\a' }
__zshrc_title_cmd() { print -rn -- $'\e]2;'"${${1//[^[:print:]]/ }[1,80]}"$'\a' }
add-zsh-hook precmd __zshrc_title_idle
add-zsh-hook preexec __zshrc_title_cmd

# Starship prompt — single binary, identical on macOS and WSL/Linux.
# Config lives in the repo at ~/.config/starship.toml. Install per machine:
#   macOS:  brew install starship
#   Linux:  curl -sS https://starship.rs/install.sh | sh -s -- -b ~/.local/bin
command -v starship >/dev/null && eval "$(starship init zsh)"

# ── Machine-local config & env ─────────────────────────────────────
# Both untracked, per-machine, kept OUT of the repo. Sourced last so
# they can override anything above.
#   ~/.zshenv.local — environment variables / secrets (API keys, tokens)
#   ~/.zshrc.local  — tool PATHs that only exist on some devices (bun, etc.)
[ -f "$HOME/.zshenv.local" ] && source "$HOME/.zshenv.local"
[ -f "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
