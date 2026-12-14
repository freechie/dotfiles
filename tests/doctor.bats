#!/usr/bin/env bats

setup() {
  export TEST_HOME="$BATS_TEST_TMPDIR/home"
  export HOME="$TEST_HOME"
  export MOCK_BIN="$TEST_HOME/.local/bin"
  mkdir -p "$TEST_HOME/.config" "$TEST_HOME/.spacemacs.d" "$MOCK_BIN"

  # shellcheck disable=SC1091
  . "$PWD/config/toolchain.sh"
}

setup_doctor_links() {
  local platform="$1"
  local platform_dir="macos"
  if [ "$platform" = "linux" ]; then
    platform_dir="ubuntu"
  fi

  ln -snf "$PWD/platforms/$platform_dir/.zshrc" "$HOME/.zshrc"
  ln -snf "$PWD/platforms/$platform_dir/.bash_profile" "$HOME/.bash_profile"
  ln -snf "$PWD/.tmux.conf" "$HOME/.tmux.conf"
  ln -snf "$PWD/nvim" "$HOME/.config/nvim"
  ln -snf "$PWD/platforms/$platform_dir/starship.toml" "$HOME/.config/starship.toml"
  ln -snf "$PWD/emacs/.spacemacs" "$HOME/.spacemacs"
  ln -snf "$PWD/emacs/local.el" "$HOME/.spacemacs.d/local.el"

  if [ "$platform" = "macos" ]; then
    ln -snf "$PWD/emacs/darwin.el" "$HOME/.spacemacs.d/darwin.el"
    mkdir -p "$HOME/.config/rex"
    ln -snf "$PWD/rex/init.lua" "$HOME/.config/rex/init.lua"
  fi
}

setup_doctor_mocks() {
  local cmd
  for cmd in brew zsh tmux lua ruby javac luarocks lldb; do
    cat > "$MOCK_BIN/$cmd" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
    chmod +x "$MOCK_BIN/$cmd"
  done

  cat > "$MOCK_BIN/nvim" <<'EOF'
#!/usr/bin/env bash
echo "NVIM v0.12.2"
EOF
  cat > "$MOCK_BIN/node" <<'EOF'
#!/usr/bin/env bash
echo "v22.0.0"
EOF
  cat > "$MOCK_BIN/npm" <<'EOF'
#!/usr/bin/env bash
echo "10.0.0"
EOF
  cat > "$MOCK_BIN/go" <<'EOF'
#!/usr/bin/env bash
echo "go version go1.23.0 linux/amd64"
EOF
  cat > "$MOCK_BIN/php" <<'EOF'
#!/usr/bin/env bash
echo "PHP 8.3.0 (cli)"
EOF
  cat > "$MOCK_BIN/composer" <<'EOF'
#!/usr/bin/env bash
echo "Composer version 2.7.0"
EOF
  cat > "$MOCK_BIN/tree-sitter" <<EOF
#!/usr/bin/env bash
echo "tree-sitter $DOTFILES_TREE_SITTER_CLI_VERSION"
EOF
  cat > "$MOCK_BIN/locale" <<'EOF'
#!/usr/bin/env bash
echo "LANG=en_US.UTF-8"
EOF
  chmod +x "$MOCK_BIN/nvim" "$MOCK_BIN/node" "$MOCK_BIN/npm" "$MOCK_BIN/go" \
    "$MOCK_BIN/php" "$MOCK_BIN/composer" "$MOCK_BIN/tree-sitter" "$MOCK_BIN/locale"
}

@test "doctor passes on valid macOS symlinks and toolchain with --skip-nvim" {
  setup_doctor_links macos
  setup_doctor_mocks

  run env HOME="$HOME" SHELL=/bin/zsh DOTFILES_PLATFORM=macos PATH="$MOCK_BIN:/usr/bin:/bin" bash ./scripts/doctor.sh --skip-nvim
  [ "$status" -eq 0 ]
  [[ "$output" == *"PASS .zshrc points to expected dotfiles target"* ]]
  [[ "$output" == *"PASS .spacemacs.d/darwin.el points to expected dotfiles target"* ]]
  [[ "$output" == *"PASS .config/rex/init.lua points to expected dotfiles target"* ]]
  [[ "$output" == *"PASS tree-sitter version $DOTFILES_TREE_SITTER_CLI_VERSION matches nvim-treesitter"* ]]
  [[ "$output" == *"Doctor summary: 0 failure(s)"* ]]
}

@test "doctor passes on valid Linux symlinks, UTF-8 locale, and toolchain with --skip-nvim" {
  setup_doctor_links linux
  setup_doctor_mocks

  run env HOME="$HOME" SHELL=/bin/zsh DOTFILES_PLATFORM=linux PATH="$MOCK_BIN:/usr/bin:/bin" bash ./scripts/doctor.sh --skip-nvim
  [ "$status" -eq 0 ]
  [[ "$output" == *"PASS UTF-8 locale available"* ]]
  [[ "$output" == *"Doctor summary: 0 failure(s)"* ]]
}

@test "doctor fails on missing and mispointed symlinks" {
  setup_doctor_links macos
  setup_doctor_mocks
  rm -f "$HOME/.zshrc"
  ln -snf /dev/null "$HOME/.tmux.conf"

  run env HOME="$HOME" SHELL=/bin/zsh DOTFILES_PLATFORM=macos PATH="$MOCK_BIN:/usr/bin:/bin" bash ./scripts/doctor.sh --skip-nvim
  [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL .zshrc is not a symlink"* ]]
  [[ "$output" == *"FAIL .tmux.conf points to /dev/null"* ]]
}

@test "doctor fails when a required tool is below minimum version" {
  setup_doctor_links macos
  setup_doctor_mocks
  cat > "$MOCK_BIN/node" <<'EOF'
#!/usr/bin/env bash
echo "v16.0.0"
EOF
  chmod +x "$MOCK_BIN/node"

  run env HOME="$HOME" SHELL=/bin/zsh DOTFILES_PLATFORM=macos PATH="$MOCK_BIN:/usr/bin:/bin" bash ./scripts/doctor.sh --skip-nvim
  [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL node version 16.0.0 is below minimum"* ]]
}

@test "doctor fails when tree-sitter version is incompatible" {
  setup_doctor_links macos
  setup_doctor_mocks
  cat > "$MOCK_BIN/tree-sitter" <<'EOF'
#!/usr/bin/env bash
echo "tree-sitter 0.26.99"
EOF
  chmod +x "$MOCK_BIN/tree-sitter"

  run env HOME="$HOME" SHELL=/bin/zsh DOTFILES_PLATFORM=macos PATH="$MOCK_BIN:/usr/bin:/bin" bash ./scripts/doctor.sh --skip-nvim
  [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL tree-sitter version 0.26.99 is incompatible"* ]]
}

@test "doctor fails on Linux when UTF-8 locale is missing" {
  setup_doctor_links linux
  setup_doctor_mocks
  cat > "$MOCK_BIN/locale" <<'EOF'
#!/usr/bin/env bash
echo "LANG=C"
EOF
  chmod +x "$MOCK_BIN/locale"

  run env HOME="$HOME" SHELL=/bin/zsh DOTFILES_PLATFORM=linux PATH="$MOCK_BIN:/usr/bin:/bin" bash ./scripts/doctor.sh --skip-nvim
  [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL UTF-8 locale not detected"* ]]
}

@test "doctor rejects unknown options" {
  run bash ./scripts/doctor.sh --bogus
  [ "$status" -eq 1 ]
  [[ "$output" == *"Unknown doctor option: --bogus"* ]]
}
