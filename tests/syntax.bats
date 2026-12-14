#!/usr/bin/env bats

@test "shellcheck passes on install.sh" {
  if ! command -v shellcheck &> /dev/null; then
    skip "shellcheck is not installed"
  fi
  run shellcheck ./install.sh
  [ "$status" -eq 0 ]
}

@test "shellcheck passes on test.sh" {
  if ! command -v shellcheck &> /dev/null; then
    skip "shellcheck is not installed"
  fi
  run shellcheck ./test.sh
  [ "$status" -eq 0 ]
}

@test "shellcheck passes on ci smoke install script" {
  if ! command -v shellcheck &> /dev/null; then
    skip "shellcheck is not installed"
  fi
  run shellcheck ./scripts/ci-smoke-install.sh
  [ "$status" -eq 0 ]
}

@test "shellcheck passes on doctor and Neovim verify scripts" {
  if ! command -v shellcheck &> /dev/null; then
    skip "shellcheck is not installed"
  fi
  run shellcheck -x ./scripts/doctor.sh ./scripts/verify-nvim.sh ./config/toolchain.sh
  if [ "$status" -ne 0 ]; then
    echo "$output"
  fi
  [ "$status" -eq 0 ]
}

@test "zshrc passes syntax check" {
  if ! command -v zsh &> /dev/null; then
    skip "zsh is not installed"
  fi
  run zsh -n .zshrc platforms/macos/.zshrc platforms/ubuntu/.zshrc
  [ "$status" -eq 0 ]
}

@test ".fzf.zsh passes syntax check" {
  if ! command -v zsh &> /dev/null; then
    skip "zsh is not installed"
  fi
  run zsh -n .fzf.zsh
  [ "$status" -eq 0 ]
}

@test "bash_profile passes syntax check" {
  run bash -n .bash_profile platforms/macos/.bash_profile platforms/ubuntu/.bash_profile
  [ "$status" -eq 0 ]
}

@test "ci smoke install script passes bash syntax check" {
  run bash -n scripts/ci-smoke-install.sh
  [ "$status" -eq 0 ]
}

@test "doctor and Neovim verify scripts pass bash syntax check" {
  run bash -n scripts/doctor.sh scripts/verify-nvim.sh config/toolchain.sh
  [ "$status" -eq 0 ]
}

@test "shared shell modules pass bash syntax check" {
  run bash -n shell/shared/platform.sh shell/bash/entrypoint.bash shell/bash/profile.bash shell/bash/common.bash shell/bash/macos.bash shell/bash/linux.bash
  [ "$status" -eq 0 ]
}

@test "shellcheck passes on shared and bash shell modules" {
  if ! command -v shellcheck &> /dev/null; then
    skip "shellcheck is not installed"
  fi
  run shellcheck -x -s bash \
    ./shell/shared/platform.sh \
    ./shell/bash/entrypoint.bash \
    ./shell/bash/profile.bash \
    ./shell/bash/common.bash \
    ./shell/bash/macos.bash \
    ./shell/bash/linux.bash
  if [ "$status" -ne 0 ]; then
    echo "$output"
  fi
  [ "$status" -eq 0 ]
}

@test "zsh shell modules pass syntax check" {
  if ! command -v zsh &> /dev/null; then
    skip "zsh is not installed"
  fi
  run bash -c '
    set -euo pipefail
    count=0
    while IFS= read -r -d "" file; do
      count=$((count + 1))
      if ! zsh -n "$file"; then
        echo "Syntax error in: $file" >&2
        exit 1
      fi
    done < <(find shell/zsh -name "*.zsh" -print0)
    [ "$count" -gt 0 ]
  '
  [ "$status" -eq 0 ]
}

@test "all Neovim and Rex lua files have valid syntax" {
  if ! command -v luac &> /dev/null; then
    skip "luac is not installed (install lua or luajit)"
  fi
  run bash -c '
    set -euo pipefail
    count=0
    while IFS= read -r -d "" file; do
      count=$((count + 1))
      if ! luac -p "$file"; then
        echo "Syntax error in: $file" >&2
        exit 1
      fi
    done < <(find nvim rex -name "*.lua" -not -path "*/python-venv/*" -print0)
    [ "$count" -gt 0 ]
  '
  [ "$status" -eq 0 ]
}

@test "verify nvim script passes contract checks" {
  if ! command -v nvim &> /dev/null; then
    skip "nvim is not installed"
  fi
  run bash scripts/verify-nvim.sh
  [ "$status" -eq 0 ]
}
