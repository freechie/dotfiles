#!/usr/bin/env bats

setup() {
  export HOME="$BATS_TEST_TMPDIR"
  export EMACS_SOCKET_NAME="$BATS_TEST_TMPDIR/emacs.sock"
}

@test "bash_profile loads shared environment" {
  run bash -lc 'source ./.bash_profile; printf "%s\n%s\n%s\n" "$EDITOR" "$VISUAL" "$LANG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"emacsclient -nw -a ''"* ]]
  [[ "$output" == *"en_US.UTF-8"* ]]
}

@test "bash_profile loads macOS-specific path and aliases" {
  run env DOTFILES_PLATFORM=macos bash -lc 'source ./.bash_profile; printf "%s\n" "$PATH"; alias icloud; type update'
  [ "$status" -eq 0 ]
  [[ "$output" == *"/opt/homebrew/bin"* ]]
  [[ "$output" == *"icloud="* ]]
  [[ "$output" == *"update is a function"* ]]
}

@test "bash_profile prefers user-installed tools over Homebrew" {
  run env DOTFILES_PLATFORM=macos bash --noprofile --norc -c '
    PATH=/usr/bin:/bin
    source ./.bash_profile
    IFS=: read -r -a path_parts <<< "$PATH"
    local_index=0
    brew_index=0
    for index in "${!path_parts[@]}"; do
      [ "${path_parts[$index]}" = "$HOME/.local/bin" ] && local_index="$index"
      [ "${path_parts[$index]}" = "/opt/homebrew/bin" ] && brew_index="$index"
    done
    [ "$local_index" -lt "$brew_index" ]
  '

  [ "$status" -eq 0 ]
}

@test "bash_profile loads Linux-specific path and update function" {
  run env DOTFILES_PLATFORM=linux PATH=/usr/bin:/bin:/usr/sbin:/sbin bash -lc 'source ./.bash_profile; printf "%s\n" "$PATH"; type update'
  [ "$status" -eq 0 ]
  [[ "$output" != *"/opt/homebrew/bin"* ]]
  [[ "$output" == *".local/bin"* ]]
  [[ "$output" == *"update is a function"* ]]
}

@test "platform profiles do not require optional language managers" {
  run env HOME="$HOME" PATH=/usr/bin:/bin bash --noprofile --norc -c '
    source ./platforms/macos/.bash_profile
    source ./platforms/ubuntu/.bash_profile
    printf "loaded\n"
  '

  [ "$status" -eq 0 ]
  [ "$output" = "loaded" ]
}

@test "macOS bash update scopes SUDO_ASKPASS and cleans up temp credentials" {
  local tmpdir="$BATS_TEST_TMPDIR/bash-update-tmp"
  mkdir -p "$tmpdir"
  run env DOTFILES_PLATFORM=macos TMPDIR="$tmpdir" CONDA_ROOT="$BATS_TEST_TMPDIR/no-conda" bash -c '
    source ./.bash_profile
    sudo() {
      while [[ "$1" == -* ]]; do
        case "$1" in
          -v) return 0 ;;
          *) shift ;;
        esac
      done
      "$@"
    }
    softwareupdate() { echo "softwareupdate:$*"; }
    brew() {
      echo "brew-$1:askpass=${SUDO_ASKPASS:+set}"
      if [ "$1" = "upgrade" ]; then
        echo "brew-upgrade:auto-update=${HOMEBREW_NO_AUTO_UPDATE:-unset}"
      fi
    }
    update
  ' <<<'secret'
  [ "$status" -eq 0 ]
  [[ "$output" == *"softwareupdate:-i -a"* ]]
  [[ "$output" == *"brew-update:askpass="* ]]
  [[ "$output" != *"brew-update:askpass=set"* ]]
  [[ "$output" == *"brew-upgrade:askpass=set"* ]]
  [[ "$output" == *"brew-upgrade:auto-update=1"* ]]
  [[ "$output" == *"brew-cleanup:askpass="* ]]
  [[ "$output" != *"brew-cleanup:askpass=set"* ]]
  [[ "$output" == *"Updates complete."* ]]
  [ -z "$(find "$tmpdir" -maxdepth 1 -name 'dotfiles-sudo.*')" ]
}

@test "macOS bash update updates conda, anaconda-navigator, and base packages" {
  local tmpdir="$BATS_TEST_TMPDIR/bash-update-conda"
  local conda_root="$BATS_TEST_TMPDIR/anaconda3"
  mkdir -p "$tmpdir" "$conda_root/bin"

  cat > "$conda_root/bin/conda" <<EOF
#!/usr/bin/env bash
echo "conda:\$*"
echo "conda-askpass=\${SUDO_ASKPASS:+set}"
if [ "\$1" = "list" ]; then
  echo "# packages in environment at $conda_root:"
  echo "anaconda-navigator        2.6.3                py312_0"
fi
EOF
  chmod +x "$conda_root/bin/conda"

  run env DOTFILES_PLATFORM=macos TMPDIR="$tmpdir" CONDA_ROOT="$conda_root" bash -c '
    source ./.bash_profile
    sudo() {
      while [[ "$1" == -* ]]; do
        case "$1" in
          -v) return 0 ;;
          *) shift ;;
        esac
      done
      "$@"
    }
    softwareupdate() { echo "softwareupdate:$*"; }
    brew() { echo "brew:$1"; }
    update
  ' <<<'secret'
  [ "$status" -eq 0 ]
  [[ "$output" == *"conda:update -y -n base conda"* ]]
  [[ "$output" == *"conda:update -y -n base anaconda-navigator"* ]]
  [[ "$output" == *"conda:update -y -n base --all"* ]]
  [[ "$output" == *"conda-askpass="* ]]
  [[ "$output" != *"conda-askpass=set"* ]]
  [[ "$output" == *"Updates complete."* ]]
  [ -z "$(find "$tmpdir" -maxdepth 1 -name 'dotfiles-sudo.*')" ]
}

@test "bash e function kickstarts LaunchAgent on macOS cold start" {
  local bin_dir="$BATS_TEST_TMPDIR/bin"
  local ready_file="$BATS_TEST_TMPDIR/server.ready"
  local launchctl_log="$BATS_TEST_TMPDIR/launchctl.log"
  mkdir -p "$bin_dir"
  cat > "$bin_dir/launchctl" <<EOF
#!/bin/sh
echo "launchctl:\$*" >> "$launchctl_log"
touch "$ready_file"
exit 0
EOF
  cat > "$bin_dir/emacsclient" <<EOF
#!/bin/sh
echo "emacsclient:\$*"
if [ "\$1" = "-e" ]; then
  [ -f "$ready_file" ] && exit 0
  exit 1
fi
exit 0
EOF
  chmod +x "$bin_dir/launchctl" "$bin_dir/emacsclient"

  run env DOTFILES_PLATFORM=macos BIN_DIR="$bin_dir" PATH="$bin_dir:/usr/bin:/bin" bash -c 'source ./.bash_profile; PATH="$BIN_DIR:$PATH"; e file.txt'
  [ "$status" -eq 0 ]
  [[ "$output" == *"emacsclient:-nw file.txt"* ]]
  [[ "$output" != *"-a"* ]]
  run cat "$launchctl_log"
  [ "$status" -eq 0 ]
  [[ "$output" == *"launchctl:kickstart"* ]]
}
