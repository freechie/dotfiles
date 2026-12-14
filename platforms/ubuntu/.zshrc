ZSHRC_DIR="${${(%):-%N}:P:h}"
export DOTFILES_ROOT="${ZSHRC_DIR:h:h}"
export DOTFILES_PLATFORM="linux"

source "$DOTFILES_ROOT/shell/zsh/entrypoint.zsh"
export GH_BROWSER=wslview

# fnm and nvm are managed in shell/zsh/lang-managers.zsh.

# juliaup PATH is in shell/zsh/path/common.zsh.
# Completions lazy-load via load_juliaup_completions; do not re-run juliaup's zsh init.
