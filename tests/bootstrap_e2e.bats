#!/usr/bin/env bats

setup() {
  export TEST_HOME="$BATS_TEST_TMPDIR/home"
  export HOME="$TEST_HOME"
  mkdir -p "$TEST_HOME/.config" "$TEST_HOME/bin" "$TEST_HOME/.oh-my-zsh"
  export PATH="$TEST_HOME/bin:$PATH"

  cat << 'EOF' > "$TEST_HOME/bin/uname"
#!/bin/bash
if [ "$1" = "-m" ]; then
  echo x86_64
else
  printf '%s\n' "${DOTFILES_TEST_UNAME:-Darwin}"
fi
EOF
  chmod +x "$TEST_HOME/bin/uname"

  for cmd in brew git lldb npm gem locale-gen update-locale apt-get chsh; do
    cat > "$TEST_HOME/bin/$cmd" <<'MOCK'
#!/bin/bash
echo "Mock $0 $@"
exit 0
MOCK
    chmod +x "$TEST_HOME/bin/$cmd"
  done

  cat > "$TEST_HOME/bin/npm" <<'MOCK'
#!/bin/bash
echo "Mock $0 $@"
exit 0
MOCK
  chmod +x "$TEST_HOME/bin/npm"

  cat > "$TEST_HOME/bin/cargo" <<'MOCK'
#!/bin/bash
echo "Mock $0 $@"
if [[ " $* " == *" tree-sitter-cli "* ]]; then
  mkdir -p "$HOME/.local/bin"
  cat > "$HOME/.local/bin/tree-sitter" <<'SCRIPT'
#!/bin/bash
echo "tree-sitter 0.26.11"
SCRIPT
  chmod +x "$HOME/.local/bin/tree-sitter"
fi
exit 0
MOCK
  chmod +x "$TEST_HOME/bin/cargo"

  cat << 'EOF' > "$TEST_HOME/bin/sudo"
#!/bin/bash
exec "$@"
EOF
  chmod +x "$TEST_HOME/bin/sudo"

cat << 'EOF' > "$TEST_HOME/bin/curl"
#!/bin/bash
if [ "$1" = "-fsSL" ] && [ "$3" = "-o" ]; then
  case "$2" in
    *github.com/neovim/neovim/releases/download/v0.12.2/nvim-linux-x86_64.tar.gz)
      : > "$4"
      ;;
    *github.com/starship/starship/releases/download/v1.25.1/starship-x86_64-unknown-linux-musl.tar.gz)
      : > "$4"
      ;;
    *static.rust-lang.org/rustup/archive/1.29.0/x86_64-unknown-linux-gnu/rustup-init)
      cat > "$4" <<'SCRIPT'
#!/bin/sh
echo "Mock rustup-init $@"
exit 0
SCRIPT
      ;;
    *)
      : > "$4"
      ;;
  esac
  echo "Mock curl $2 -> $4"
  exit 0
fi
echo "Mock $0 $@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/curl"

  cat << 'EOF' > "$TEST_HOME/bin/shasum"
#!/bin/bash
if [ "$1" = "-a" ] && [ "$2" = "256" ]; then
  case "$(basename "$3")" in
    install.sh)
      echo "f3e91784ffeda32bc397de7acc1154724cc47522a459c9ac656cca176eeba457  $3"
      ;;
    nvim-linux-x86_64.tar.gz)
      echo "31cf85945cb600d96cdf69f88bc68bec814acbff50863c5546adef3a1bcef260  $3"
      ;;
    starship-x86_64-unknown-linux-musl.tar.gz)
      echo "c6ddd3ecb9c0071a2ad38d98cee748160066b7c4f197421268058f4a5d6f8504  $3"
      ;;
    rustup-init)
      echo "4acc9acc76d5079515b46346a485974457b5a79893cfb01112423c89aeb5aa10  $3"
      ;;
    *)
      echo "unexpected checksum input: $3" >&2
      exit 1
      ;;
  esac
  exit 0
fi
exit 1
EOF
  chmod +x "$TEST_HOME/bin/shasum"

  cat << 'EOF' > "$TEST_HOME/bin/tar"
#!/bin/bash
archive=""
dest=""
while [ "$#" -gt 0 ]; do
  if [ "$1" = "-xzf" ]; then
    archive="$2"
    shift 2
    continue
  fi
  if [ "$1" = "-C" ]; then
    dest="$2"
    shift 2
    continue
  fi
  shift
done
case "$(basename "$archive")" in
  nvim-linux-x86_64.tar.gz)
    mkdir -p "$dest/nvim-linux-x86_64/bin"
    touch "$dest/nvim-linux-x86_64/bin/nvim"
    echo "Mock tar extracted Neovim to $dest"
    ;;
  starship-x86_64-unknown-linux-musl.tar.gz)
    mkdir -p "$dest"
    cat > "$dest/starship" <<'SCRIPT'
#!/bin/sh
echo "Mock starship $@"
exit 0
SCRIPT
    echo "Mock tar extracted starship to $dest"
    ;;
  *)
    echo "Unexpected tar archive: $archive" >&2
    exit 1
    ;;
esac
exit 0
EOF
  chmod +x "$TEST_HOME/bin/tar"

  cat << 'EOF' > "$TEST_HOME/.oh-my-zsh/oh-my-zsh.sh"
#!/bin/bash
return 0
EOF
  chmod +x "$TEST_HOME/.oh-my-zsh/oh-my-zsh.sh"
}

install_for_platform() {
  local platform="$1"
  local uname_value="$2"
  env DOTFILES_PLATFORM="$platform" DOTFILES_TEST_UNAME="$uname_value" bash -c 'echo "y" | ./install.sh'
}

prepare_lazy_stub() {
  export XDG_DATA_HOME="$BATS_TEST_TMPDIR/xdg-data"
  mkdir -p "$XDG_DATA_HOME/nvim/lazy/lazy.nvim/lua/lazy/manage"

  cat << 'EOF' > "$XDG_DATA_HOME/nvim/lazy/lazy.nvim/lua/lazy/init.lua"
local M = {}

function M.setup(_, opts)
  local log_path = vim.env.LAZY_STUB_LOG
  if log_path and log_path ~= "" then
    require("lazy.manage.lock").update()
    local install_missing = opts and opts.install and opts.install.missing
    local checker_enabled = opts and opts.checker and opts.checker.enabled
    local file = assert(io.open(log_path, "a"))
    file:write("install_missing=", tostring(install_missing), "\n")
    file:write("checker_enabled=", tostring(checker_enabled), "\n")
    file:close()
  end
  return nil
end

return M
EOF

  cat << 'EOF' > "$XDG_DATA_HOME/nvim/lazy/lazy.nvim/lua/lazy/manage/lock.lua"
local M = {}

function M.update()
  local log_path = vim.env.LAZY_STUB_LOG
  if log_path and log_path ~= "" then
    local file = assert(io.open(log_path, "a"))
    file:write("lock_update=true\n")
    file:close()
  end
end

return M
EOF
}

@test "installed zsh entrypoint bootstraps from symlinked home" {
  run install_for_platform macos Darwin
  [ "$status" -eq 0 ]

  mkdir -p "$HOME/.nvm"
  printf '%s\n' '# nvm stub' > "$HOME/.nvm/nvm.sh"
  run env HOME="$HOME" DOTFILES_TEST_UNAME=Darwin DOTFILES_DISABLE_FNM=1 APPLE_INTERFACE_STYLE=Light zsh -c 'source "$HOME/.zshrc" 2>"$HOME/zsh.err"; alias gs; alias icloud; typeset -f update; which node; type _noarg_hl; printf "platform:%s\n" "$DOTFILES_PLATFORM"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"gs='git status -sb'"* ]]
  [[ "$output" == *"icloud='cd ~/Library/Mobile\\ Documents/com~apple~CloudDocs'"* ]]
  [[ "$output" == *"softwareupdate -i -a"* ]]
  [[ "$output" == *"HOMEBREW_NO_AUTO_UPDATE=1 brew upgrade"* ]]
  [[ "$output" == *"node ()"* ]]
  [[ "$output" == *"_noarg_hl is a shell function"* ]]
  [[ "$output" == *"platform:macos"* ]]
}

@test "installed linux zsh entrypoint bootstraps from symlinked home" {
  run install_for_platform linux Linux
  [ "$status" -eq 0 ]

  mkdir -p "$HOME/.nvm"
  printf '%s\n' '# nvm stub' > "$HOME/.nvm/nvm.sh"
  run env HOME="$HOME" DOTFILES_TEST_UNAME=Linux DOTFILES_DISABLE_FNM=1 zsh -c 'source "$HOME/.zshrc" 2>"$HOME/zsh.err"; alias gs; typeset -f update; which node; type _noarg_hl; if alias icloud >/dev/null 2>&1; then echo "icloud:present"; else echo "icloud:missing"; fi; printf "platform:%s\n" "$DOTFILES_PLATFORM"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"gs='git status -sb'"* ]]
  [[ "$output" == *"apt-get update"* ]]
  [[ "$output" == *"node ()"* ]]
  [[ "$output" == *"_noarg_hl is a shell function"* ]]
  [[ "$output" == *"icloud:missing"* ]]
  [[ "$output" == *"platform:linux"* ]]
}

@test "installed macOS bash entrypoint bootstraps from symlinked home" {
  run install_for_platform macos Darwin
  [ "$status" -eq 0 ]

  run env HOME="$HOME" DOTFILES_TEST_UNAME=Darwin APPLE_INTERFACE_STYLE=Light bash -lc 'source "$HOME/.bash_profile"; alias icloud; type update; printf "platform:%s\nPATH:%s\n" "$DOTFILES_PLATFORM" "$PATH"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"icloud="* ]]
  [[ "$output" == *"update is a function"* ]]
  [[ "$output" == *"softwareupdate -i -a"* ]]
  [[ "$output" == *"HOMEBREW_NO_AUTO_UPDATE=1 brew upgrade"* ]]
  [[ "$output" == *"platform:macos"* ]]
  [[ "$output" == *"/opt/homebrew/bin"* ]]
}

@test "installed linux bash entrypoint bootstraps from symlinked home" {
  run install_for_platform linux Linux
  [ "$status" -eq 0 ]

  run env HOME="$HOME" DOTFILES_TEST_UNAME=Linux bash -lc 'source "$HOME/.bash_profile"; type update; printf "platform:%s\nPATH:%s\n" "$DOTFILES_PLATFORM" "$PATH"; if alias icloud >/dev/null 2>&1; then echo "icloud:present"; else echo "icloud:missing"; fi'
  [ "$status" -eq 0 ]
  [[ "$output" == *"update is a function"* ]]
  [[ "$output" == *"apt-get update"* ]]
  [[ "$output" == *"platform:linux"* ]]
  [[ "$output" == *".local/bin"* ]]
  [[ "$output" == *"icloud:missing"* ]]
}

@test "installed tmux config parses after install" {
  if ! command -v tmux >/dev/null 2>&1; then
    skip "tmux is not installed"
  fi

  run install_for_platform macos Darwin
  [ "$status" -eq 0 ]

  local socket="bats_tmux_e2e_$$"
  local tmux_tmpdir
  tmux_tmpdir="$(mktemp -d /tmp/dotfiles-tmux.XXXXXX)"
  run env HOME="$HOME" DOTFILES_TEST_UNAME=Darwin TMUX_TMPDIR="$tmux_tmpdir" tmux -L "$socket" -f "$HOME/.tmux.conf" start-server \; show -g prefix \; kill-server
  if [ "$status" -ne 0 ] && [[ "$output" == *"Operation not permitted"* ]]; then
    skip "tmux socket creation blocked by sandbox"
  fi
  [ "$status" -eq 0 ]
}

@test "installed linux tmux config parses after install" {
  if ! command -v tmux >/dev/null 2>&1; then
    skip "tmux is not installed"
  fi

  run install_for_platform linux Linux
  [ "$status" -eq 0 ]

  local socket="bats_tmux_e2e_linux_$$"
  local tmux_tmpdir
  tmux_tmpdir="$(mktemp -d /tmp/dotfiles-tmux.XXXXXX)"
  run env HOME="$HOME" DOTFILES_TEST_UNAME=Linux TMUX_TMPDIR="$tmux_tmpdir" tmux -L "$socket" -f "$HOME/.tmux.conf" start-server \; show -g prefix \; kill-server
  if [ "$status" -ne 0 ] && [[ "$output" == *"Operation not permitted"* ]]; then
    skip "tmux socket creation blocked by sandbox"
  fi
  [ "$status" -eq 0 ]
}

@test "installed neovim config loads headless with stub lazy bootstrap" {
  if ! command -v nvim >/dev/null 2>&1; then
    skip "nvim is not installed"
  fi

  run install_for_platform macos Darwin
  [ "$status" -eq 0 ]

  prepare_lazy_stub

  run env HOME="$HOME" DOTFILES_TEST_UNAME=Darwin XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$XDG_DATA_HOME" nvim --headless '+quitall'
  [ "$status" -eq 0 ]
}

@test "installed linux neovim config loads headless with stub lazy bootstrap" {
  if ! command -v nvim >/dev/null 2>&1; then
    skip "nvim is not installed"
  fi

  run install_for_platform linux Linux
  [ "$status" -eq 0 ]

  prepare_lazy_stub

  run env HOME="$HOME" DOTFILES_TEST_UNAME=Linux XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$XDG_DATA_HOME" nvim --headless '+quitall'
  [ "$status" -eq 0 ]
}

@test "installed neovim CI smoke disables lazy network installs" {
  if ! command -v nvim >/dev/null 2>&1; then
    skip "nvim is not installed"
  fi

  run install_for_platform macos Darwin
  [ "$status" -eq 0 ]

  prepare_lazy_stub
  local lazy_stub_log="$BATS_TEST_TMPDIR/lazy-stub.log"

  run env HOME="$HOME" DOTFILES_TEST_UNAME=Darwin DOTFILES_CI_SMOKE_NVIM=1 LAZY_STUB_LOG="$lazy_stub_log" XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$XDG_DATA_HOME" nvim --headless '+quitall'
  [ "$status" -eq 0 ]

  run cat "$lazy_stub_log"
  [ "$status" -eq 0 ]
  [[ "$output" == *"install_missing=false"* ]]
  [[ "$output" == *"checker_enabled=false"* ]]
  [[ "$output" != *"lock_update=true"* ]]
}

@test "installed neovim CI lock-readonly keeps installs enabled without lock updates" {
  if ! command -v nvim >/dev/null 2>&1; then
    skip "nvim is not installed"
  fi

  run install_for_platform macos Darwin
  [ "$status" -eq 0 ]

  prepare_lazy_stub
  local lazy_stub_log="$BATS_TEST_TMPDIR/lazy-lock-readonly-stub.log"

  run env HOME="$HOME" DOTFILES_TEST_UNAME=Darwin DOTFILES_CI_LOCK_READONLY=1 LAZY_STUB_LOG="$lazy_stub_log" XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$XDG_DATA_HOME" nvim --headless '+quitall'
  [ "$status" -eq 0 ]

  run cat "$lazy_stub_log"
  [ "$status" -eq 0 ]
  [[ "$output" == *"install_missing=true"* ]]
  [[ "$output" == *"checker_enabled=true"* ]]
  [[ "$output" != *"lock_update=true"* ]]
}

@test "installed neovim removes a stale nvim-treesitter master checkout" {
  if ! command -v nvim >/dev/null 2>&1; then
    skip "nvim is not installed"
  fi

  run install_for_platform macos Darwin
  [ "$status" -eq 0 ]

  prepare_lazy_stub
  local treesitter_dir="$XDG_DATA_HOME/nvim/lazy/nvim-treesitter"
  mkdir -p "$treesitter_dir/lua"
  printf '%s\n' 'return { setup = function() end }' > "$treesitter_dir/lua/nvim-treesitter.lua"

  run env HOME="$HOME" DOTFILES_TEST_UNAME=Darwin DOTFILES_CI_SMOKE_NVIM=1 XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$XDG_DATA_HOME" nvim --headless '+quitall'
  [ "$status" -eq 0 ]
  [ ! -e "$treesitter_dir" ]
}

@test "installed neovim keeps a main-branch nvim-treesitter checkout" {
  if ! command -v nvim >/dev/null 2>&1; then
    skip "nvim is not installed"
  fi

  run install_for_platform macos Darwin
  [ "$status" -eq 0 ]

  prepare_lazy_stub
  local treesitter_dir="$XDG_DATA_HOME/nvim/lazy/nvim-treesitter"
  mkdir -p "$treesitter_dir/lua/nvim-treesitter"
  printf '%s\n' 'return {}' > "$treesitter_dir/lua/nvim-treesitter/init.lua"

  run env HOME="$HOME" DOTFILES_TEST_UNAME=Darwin DOTFILES_CI_SMOKE_NVIM=1 XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$XDG_DATA_HOME" nvim --headless '+quitall'
  [ "$status" -eq 0 ]
  [ -f "$treesitter_dir/lua/nvim-treesitter/init.lua" ]
}
