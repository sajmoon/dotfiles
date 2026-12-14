# zshenv — managed by rcm (~/.zshenv -> ~/.dotfiles/zshenv)
# Read by every zsh, also scripts and agent shells: keep it small.

# Ubuntu's /etc/zsh/zshrc runs compinit; zshrc runs its own. Skip the first.
skip_global_compinit=1

[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
