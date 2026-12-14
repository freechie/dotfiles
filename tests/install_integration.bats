#!/usr/bin/env bats

setup() {
  export TEST_HOME="$BATS_TEST_TMPDIR/home"
  export HOME="$TEST_HOME"
  mkdir -p "$TEST_HOME/.config"
  mkdir -p "$TEST_HOME/bin"

  # Create mock bin directory
  export PATH="$TEST_HOME/bin:$PATH"

  cat << 'EOF' > "$TEST_HOME/bin/uname"
#!/bin/bash
if [ "$1" = "-m" ]; then
echo x86_64
else
echo Darwin
fi
EOF
  chmod +x "$TEST_HOME/bin/uname"

  # Mock `brew` to echo commands and succeed
  cat << 'EOF' > "$TEST_HOME/bin/brew"
#!/bin/bash
echo "Mock brew $@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/brew"

  cat << 'EOF' > "$TEST_HOME/bin/apt-get"
#!/bin/bash
echo "Mock apt-get $@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/apt-get"

  cat << 'EOF' > "$TEST_HOME/bin/sudo"
#!/bin/bash
exec "$@"
EOF
  chmod +x "$TEST_HOME/bin/sudo"

  cat << 'EOF' > "$TEST_HOME/bin/npm"
#!/bin/bash
echo "Mock npm $@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/npm"

  cat << 'EOF' > "$TEST_HOME/bin/cargo"
#!/bin/bash
echo "Mock cargo $@"
if [[ " $* " == *" tree-sitter-cli "* ]]; then
  mkdir -p "$HOME/.local/bin"
  cat > "$HOME/.local/bin/tree-sitter" <<'SCRIPT'
#!/bin/bash
echo "tree-sitter 0.26.11"
SCRIPT
  chmod +x "$HOME/.local/bin/tree-sitter"
fi
exit 0
EOF
  chmod +x "$TEST_HOME/bin/cargo"

  cat << 'EOF' > "$TEST_HOME/bin/gem"
#!/bin/bash
echo "Mock gem $@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/gem"

  cat << 'EOF' > "$TEST_HOME/bin/locale-gen"
#!/bin/bash
echo "Mock locale-gen $@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/locale-gen"

  cat << 'EOF' > "$TEST_HOME/bin/update-locale"
#!/bin/bash
echo "Mock update-locale $@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/update-locale"

  # Mock `git`
  cat << 'EOF' > "$TEST_HOME/bin/git"
#!/bin/bash
echo "Mock git $@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/git"

  # Mock `curl`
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
echo "Mock curl $@"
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

  # Mock `lldb` so macOS check doesn't fail/warn
  cat << 'EOF' > "$TEST_HOME/bin/lldb"
#!/bin/bash
exit 0
EOF
  chmod +x "$TEST_HOME/bin/lldb"

}

@test "install.sh creates symlinks when run interactively (mocked 'y')" {
  # Pipe "y" to install.sh
  run env DOTFILES_PLATFORM=macos bash -c 'echo "y" | ./install.sh'
  
  [ "$status" -eq 0 ]
  
  # Assert symlinks were created and point to correct targets
  local dir="$(pwd)"

  [ -L "$HOME/.zshrc" ]
  [[ "$(readlink "$HOME/.zshrc")" == "$dir/platforms/macos/.zshrc" ]]
  [ -L "$HOME/.tmux.conf" ]
  [[ "$(readlink "$HOME/.tmux.conf")" == "$dir/.tmux.conf" ]]
  [ -L "$HOME/.bash_profile" ]
  [[ "$(readlink "$HOME/.bash_profile")" == "$dir/platforms/macos/.bash_profile" ]]
  [ -L "$HOME/.fzf.zsh" ]
  [[ "$(readlink "$HOME/.fzf.zsh")" == "$dir/.fzf.zsh" ]]
  [ -L "$HOME/.config/nvim" ]
  [[ "$(readlink "$HOME/.config/nvim")" == "$dir/nvim" ]]
  [ -L "$HOME/.config/starship.toml" ]
  [[ "$(readlink "$HOME/.config/starship.toml")" == "$dir/platforms/macos/starship.toml" ]]
  [ -L "$HOME/.gitconfig" ]
  [[ "$(readlink "$HOME/.gitconfig")" == "$dir/.gitconfig" ]]
  [ ! -e "$HOME/.gitignore_global" ]
  [ -L "$HOME/.spacemacs" ]
  [[ "$(readlink "$HOME/.spacemacs")" == "$dir/emacs/.spacemacs" ]]
  [ -L "$HOME/.spacemacs.d/local.el" ]
  [[ "$(readlink "$HOME/.spacemacs.d/local.el")" == "$dir/emacs/local.el" ]]
  [ -L "$HOME/.spacemacs.d/darwin.el" ]
  [[ "$(readlink "$HOME/.spacemacs.d/darwin.el")" == "$dir/emacs/darwin.el" ]]
  [ -L "$HOME/.spacemacs.d/windows.el" ]
  [[ "$(readlink "$HOME/.spacemacs.d/windows.el")" == "$dir/emacs/windows.el" ]]
  [ -L "$HOME/.config/rex/init.lua" ]
  [[ "$(readlink "$HOME/.config/rex/init.lua")" == "$dir/rex/init.lua" ]]
  [ -L "$HOME/Library/Application Support/com.mitchellh.ghostty/config" ]
  [[ "$(readlink "$HOME/Library/Application Support/com.mitchellh.ghostty/config")" == "$dir/ghostty/config.macos" ]]
  [ -f "$HOME/Library/Application Support/Rectangle Pro/RectangleProConfig.json" ]
  cmp -s "$dir/RectangleProConfig.json" "$HOME/Library/Application Support/Rectangle Pro/RectangleProConfig.json"
}

@test "install.sh backups existing files correctly" {
  # Create a real file at ~/.zshrc before running
  echo "dummy zshrc" > "$HOME/.zshrc"
  
  run env DOTFILES_PLATFORM=macos bash -c 'echo "y" | ./install.sh'
  [ "$status" -eq 0 ]
  
  # It should now be a symlink
  [ -L "$HOME/.zshrc" ]
  
  # Check if a backup directory was created and contains the backup
  backup_dir=$(ls -d "$HOME"/dotfiles_backup_* | head -n 1)
  [ -n "$backup_dir" ]
  [ -f "$backup_dir/.zshrc" ]
  
  # The backup should contain the content we wrote
  run cat "$backup_dir/.zshrc"
  [ "$output" = "dummy zshrc" ]
}

@test "install.sh does not backup existing symlinks" {
  # Create a dummy symlink
  ln -s /dev/null "$HOME/.zshrc"
  
  run env DOTFILES_PLATFORM=macos bash -c 'echo "y" | ./install.sh'
  [ "$status" -eq 0 ]
  
  # Symlink should be overwritten to point to real .zshrc
  link_target=$(readlink "$HOME/.zshrc")
  [[ "$link_target" == *"/dotfiles/platforms/macos/.zshrc" ]]
  
  # Backup dir should either be empty or contain nothing for .zshrc
  backup_dir=$(ls -d "$HOME"/dotfiles_backup_* 2>/dev/null | head -n 1 || true)
  if [ -n "$backup_dir" ]; then
    [ ! -f "$backup_dir/.zshrc" ]
  fi
}

@test "install.sh runs brew bundle" {
  run env DOTFILES_PLATFORM=macos bash -c 'echo "y" | ./install.sh'
  [[ "$output" == *"Mock brew bundle install --file="* ]]
  [[ "$output" == *"/Brewfile"* ]]
  [[ "$output" == *"--no-upgrade --jobs=1"* ]]
  [[ "$output" == *"Installing macOS dependencies from Brewfile"* ]]
}

@test "install.sh retries brew bundle on Homebrew Cellar lock" {
  cat << EOF > "$TEST_HOME/bin/brew"
#!/bin/bash
echo "Mock brew \$@" >> "$TEST_HOME/brew.log"
if [ "\${1:-}" = "bundle" ]; then
  count=0
  if [ -f "$TEST_HOME/brew-attempts" ]; then
    count=\$(cat "$TEST_HOME/brew-attempts")
  fi
  count=\$((count + 1))
  echo "\$count" > "$TEST_HOME/brew-attempts"
  if [ "\$count" -eq 1 ]; then
    echo "A \`brew install --formula luajit\` process has already locked /opt/homebrew/Cellar/luajit." >&2
    exit 1
  fi
fi
echo "Mock brew \$@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/brew"

  run env DOTFILES_PLATFORM=macos DOTFILES_BREW_BUNDLE_RETRY_DELAY_SECONDS=0 bash -c 'echo "y" | ./install.sh'
  [ "$status" -eq 0 ]
  [[ "$output" == *"Homebrew Cellar lock detected; retrying brew bundle install (1/3) in 0 seconds..."* ]]

  run grep -c '^Mock brew bundle install --file=' "$TEST_HOME/brew.log"
  [ "$status" -eq 0 ]
  [ "$output" = "2" ]
}

@test "install.sh does not retry non-lock brew bundle failures" {
  cat << EOF > "$TEST_HOME/bin/brew"
#!/bin/bash
echo "Mock brew \$@" >> "$TEST_HOME/brew.log"
if [ "\${1:-}" = "bundle" ]; then
  echo "Formula unavailable" >&2
  exit 42
fi
echo "Mock brew \$@"
exit 0
EOF
  chmod +x "$TEST_HOME/bin/brew"

  run env DOTFILES_PLATFORM=macos DOTFILES_BREW_BUNDLE_RETRY_DELAY_SECONDS=0 bash -c 'echo "y" | ./install.sh'
  [ "$status" -eq 42 ]
  [[ "$output" == *"Formula unavailable"* ]]
  [[ "$output" != *"Homebrew Cellar lock detected"* ]]

  run grep -c '^Mock brew bundle install --file=' "$TEST_HOME/brew.log"
  [ "$status" -eq 0 ]
  [ "$output" = "1" ]
}

@test "install.sh uses Linux Ghostty path when platform is Linux" {
  run env DOTFILES_PLATFORM=linux bash -c 'echo "y" | ./install.sh'
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping Homebrew on Linux."* ]]
  [[ "$output" == *"Mock apt-get update"* ]]
  [[ "$output" == *"Mock apt-get install -y git curl zsh tmux fzf ripgrep fd-find bat xclip build-essential zoxide eza zsh-autosuggestions zsh-syntax-highlighting python3 python3-venv python3-pip nodejs npm ruby-full golang-go clangd php-cli php-mbstring php-xml composer default-jdk luarocks locales texlive-latex-base"* ]]
  [[ "$output" == *"Installing pinned Neovim 0.12.2 from upstream release (nvim-linux-x86_64.tar.gz)"* ]]
  [[ "$output" == *"Mock curl https://github.com/neovim/neovim/releases/download/v0.12.2/nvim-linux-x86_64.tar.gz"* ]]
  [[ "$output" == *"Mock tar extracted Neovim to "* ]]
  [[ "$output" == *"Installing rustup 1.29.0..."* || "$output" == *"rustup is already installed."* ]]
  if [[ "$output" == *"Installing rustup 1.29.0..."* ]]; then
    [[ "$output" == *"Mock rustup-init -y --profile minimal"* ]]
  fi
  [[ "$output" == *"Mock locale-gen en_US.UTF-8"* ]]
  [[ "$output" == *"Mock update-locale LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8"* ]]
  [[ "$output" == *"Installing tree-sitter-cli 0.26.11 via cargo..."* || "$output" == *"tree-sitter-cli 0.26.11 is already installed."* ]]
  if [[ "$output" == *"Installing tree-sitter-cli 0.26.11 via cargo..."* ]]; then
    [[ "$output" == *"Mock cargo install --locked --force --root $HOME/.local --version 0.26.11 tree-sitter-cli"* ]]
  fi
  [[ "$output" == *"Installing hunkdiff for Git Hunk aliases..."* || "$output" == *"hunkdiff is already installed."* ]]
  if [[ "$output" == *"Installing hunkdiff for Git Hunk aliases..."* ]]; then
    [[ "$output" == *"Mock npm install -g --prefix $HOME/.local hunkdiff"* ]]
  fi
  [[ "$output" == *"Installing Node.js Neovim host..."* ]]
  [[ "$output" == *"Mock npm install -g --prefix $HOME/.local neovim"* ]]
  [[ "$output" == *"Installing Ruby Neovim host..."* ]]
  [[ "$output" == *"Mock gem install --user-install neovim"* ]]
  [[ "$output" == *"Installing starship 1.25.1..."* || "$output" == *"starship is already installed."* ]]
  [[ "$output" == *"Skipping Neovim bootstrap: non-interactive session."* ]]
  [[ "$output" != *"Mock brew bundle install --file="* ]]

  local dir="$(pwd)"
  [ -L "$HOME/.config/ghostty/config" ]
  [[ "$(readlink "$HOME/.config/ghostty/config")" == "$dir/ghostty/config.linux" ]]
  [ -L "$HOME/.zshrc" ]
  [[ "$(readlink "$HOME/.zshrc")" == "$dir/platforms/ubuntu/.zshrc" ]]
  [ -L "$HOME/.bash_profile" ]
  [[ "$(readlink "$HOME/.bash_profile")" == "$dir/platforms/ubuntu/.bash_profile" ]]
  [ -L "$HOME/.config/starship.toml" ]
  [[ "$(readlink "$HOME/.config/starship.toml")" == "$dir/platforms/ubuntu/starship.toml" ]]
  [ -L "$HOME/.spacemacs" ]
  [[ "$(readlink "$HOME/.spacemacs")" == "$dir/emacs/.spacemacs" ]]
  [ -L "$HOME/.spacemacs.d/local.el" ]
  [[ "$(readlink "$HOME/.spacemacs.d/local.el")" == "$dir/emacs/local.el" ]]
  [ -L "$HOME/.spacemacs.d/darwin.el" ]
  [[ "$(readlink "$HOME/.spacemacs.d/darwin.el")" == "$dir/emacs/darwin.el" ]]
  [ -L "$HOME/.spacemacs.d/windows.el" ]
  [[ "$(readlink "$HOME/.spacemacs.d/windows.el")" == "$dir/emacs/windows.el" ]]
  [ ! -e "$HOME/.config/rex/init.lua" ]
  [ ! -e "$HOME/Library/Application Support/Rectangle Pro/RectangleProConfig.json" ]
}

@test "install.sh backs up existing .config files correctly" {
  # Create a real file at ~/.config/starship.toml before running
  echo "dummy starship config" > "$HOME/.config/starship.toml"

  run env DOTFILES_PLATFORM=macos bash -c 'echo "y" | ./install.sh'
  [ "$status" -eq 0 ]

  # It should now be a symlink
  [ -L "$HOME/.config/starship.toml" ]

  # Backup directory should contain the original file with original content
  backup_dir=$(ls -d "$HOME"/dotfiles_backup_* | head -n 1)
  [ -n "$backup_dir" ]
  [ -f "$backup_dir/starship.toml" ]

  run cat "$backup_dir/starship.toml"
  [ "$output" = "dummy starship config" ]
}

@test "no backup files created when nothing to back up" {
  # Clean HOME — no pre-existing files to back up
  run env DOTFILES_PLATFORM=macos bash -c 'echo "y" | ./install.sh'
  [ "$status" -eq 0 ]

  # Backup dir may be created (mkdir -p) but should contain no files
  backup_dir=$(ls -d "$HOME"/dotfiles_backup_* 2>/dev/null | head -n 1 || true)
  if [ -n "$backup_dir" ]; then
    local file_count
    file_count=$(find "$backup_dir" -type f | wc -l | tr -d ' ')
    [ "$file_count" -eq 0 ]
  fi
}

@test "install.sh removes obsolete .gitignore_global symlink but keeps regular file" {
  ln -s "$PWD/.gitignore_global" "$HOME/.gitignore_global"

  run env DOTFILES_PLATFORM=macos DOTFILES_CI_SMOKE_INSTALL=1 bash -c 'echo "y" | ./install.sh --skip-deps'
  [ "$status" -eq 0 ]
  [[ "$output" == *"Removing obsolete $HOME/.gitignore_global"* ]]
  [ ! -L "$HOME/.gitignore_global" ]
  [ ! -e "$HOME/.gitignore_global" ]

  echo "keep me" > "$HOME/.gitignore_global"
  run env DOTFILES_PLATFORM=macos DOTFILES_CI_SMOKE_INSTALL=1 bash -c 'echo "y" | ./install.sh --skip-deps'
  [ "$status" -eq 0 ]
  [ -f "$HOME/.gitignore_global" ]
  [ ! -L "$HOME/.gitignore_global" ]
  [ "$(cat "$HOME/.gitignore_global")" = "keep me" ]
}

@test "install.sh copies Ghostty terminfo on macOS and skips when absent" {
  local terminfo_src="$BATS_TEST_TMPDIR/ghostty-terminfo"
  mkdir -p "$terminfo_src/78" "$terminfo_src/67"
  printf 'xterm-ghostty-data\n' > "$terminfo_src/78/xterm-ghostty"
  printf 'ghostty-data\n' > "$terminfo_src/67/ghostty"

  run env DOTFILES_PLATFORM=macos DOTFILES_CI_SMOKE_INSTALL=1 DOTFILES_GHOSTTY_TERMINFO_DIR="$terminfo_src" bash -c 'echo "y" | ./install.sh --skip-deps'
  [ "$status" -eq 0 ]
  [[ "$output" == *"Installed Ghostty terminfo for Emacs."* ]]
  cmp -s "$terminfo_src/78/xterm-ghostty" "$HOME/.terminfo/78/xterm-ghostty"
  cmp -s "$terminfo_src/67/ghostty" "$HOME/.terminfo/67/ghostty"

  rm -rf "$HOME/.terminfo"
  run env DOTFILES_PLATFORM=macos DOTFILES_CI_SMOKE_INSTALL=1 DOTFILES_GHOSTTY_TERMINFO_DIR="$BATS_TEST_TMPDIR/no-ghostty" bash -c 'echo "y" | ./install.sh --skip-deps'
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping Ghostty terminfo: Ghostty.app is not installed."* ]]
  [ ! -e "$HOME/.terminfo" ]
}
