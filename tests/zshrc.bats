#!/usr/bin/env bats

setup() {
  export ZDOTDIR="$BATS_TEST_TMPDIR"
  mkdir -p "$BATS_TEST_TMPDIR/.oh-my-zsh"
  touch "$BATS_TEST_TMPDIR/.oh-my-zsh/oh-my-zsh.sh"
  export HOME="$BATS_TEST_TMPDIR"
  export APPLE_INTERFACE_STYLE="Light"
  export ZSHRC_STDERR="$BATS_TEST_TMPDIR/zshrc_stderr"
  export EMACS_SOCKET_NAME="$BATS_TEST_TMPDIR/emacs.sock"
}

teardown() {
  if [ -f "$ZSHRC_STDERR" ] && grep -iE '(error:|fatal:|segfault|panic|parse error)' "$ZSHRC_STDERR"; then
    echo "Unexpected zshrc stderr in $ZSHRC_STDERR" >&2
    return 1
  fi
}

@test "zshrc sources without fatal errors" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo ok"
  [ "$status" -eq 0 ]
  [ "$output" = "ok" ]
  # Check stderr for real errors (not 'command not found' for optional tools)
  if [ -f "$ZSHRC_STDERR" ]; then
    run grep -iE '(error:|fatal:|segfault|panic)' "$ZSHRC_STDERR"
    [ "$status" -eq 1 ]  # grep should find nothing (exit 1 = no match)
  fi
}

@test "zshrc sets basic environment variables" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo \$EDITOR"
  [ "$status" -eq 0 ]
  [ -n "$output" ]
  [ "$output" = "emacsclient -nw -a ''" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo \$VISUAL"
  [ -n "$output" ]
  [ "$output" = "emacsclient -nw -a ''" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo \$LANG"
  [ -n "$output" ]
  [ "$output" = "en_US.UTF-8" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo \$HISTSIZE"
  [ -n "$output" ]
  [ "$output" = "50000" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo \$SAVEHIST"
  [ -n "$output" ]
  [ "$output" = "50000" ]
}

@test "zshrc creates expected aliases" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias cat"
  if [ "$status" -eq 0 ]; then
    [ "$output" = "cat=bat" ]
  else
    [ "$status" -eq 1 ]
  fi

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias ls"
  if [ "$status" -eq 0 ]; then
    [[ "$output" == *"ls='eza --icons'"* ]]
  else
    [ "$status" -eq 1 ]
  fi

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias lg"
  [ "$output" = "lg=lazygit" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias gs"
  [ "$output" = "gs='git status -sb'" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; whence -w e"
  [ "$output" = "e: function" ]

  # Safety aliases
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias rm"
  [ "$output" = "rm='rm -i'" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias cp"
  [ "$output" = "cp='cp -i'" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias mv"
  [ "$output" = "mv='mv -i'" ]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias cd"
  if [ "$status" -eq 0 ]; then
    [ "$output" = "cd=z" ]
  else
    [ "$status" -eq 1 ]
  fi
}

@test "zshrc enables aliases when supporting tools exist" {
  mkdir -p "$BATS_TEST_TMPDIR/bin"

  cat > "$BATS_TEST_TMPDIR/bin/zoxide" <<'EOF'
#!/bin/sh
echo 'z() { builtin cd "$@"; }'
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/zoxide"

  cat > "$BATS_TEST_TMPDIR/bin/eza" <<'EOF'
#!/bin/sh
exit 0
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/eza"

  cat > "$BATS_TEST_TMPDIR/bin/bat" <<'EOF'
#!/bin/sh
exit 0
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/bat"

  run env DOTFILES_PLATFORM=linux PATH="$BATS_TEST_TMPDIR/bin:/usr/bin:/bin" zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias cd; alias ls; alias cat"
  [ "$status" -eq 0 ]
  [[ "$output" == *"cd=z"* ]]
  [[ "$output" == *"ls='eza --icons'"* ]]
  [[ "$output" == *"cat=bat"* ]]
}

@test "zshrc enables icon aliases on macOS" {
  mkdir -p "$BATS_TEST_TMPDIR/bin"

  cat > "$BATS_TEST_TMPDIR/bin/eza" <<'EOF'
#!/bin/sh
exit 0
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/eza"

  run env DOTFILES_PLATFORM=macos PATH="$BATS_TEST_TMPDIR/bin:/usr/bin:/bin" zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias ls"
  [ "$status" -eq 0 ]
  [[ "$output" == *"ls='eza --icons'"* ]]
}

@test "zshrc enables icon aliases on Linux when explicitly requested" {
  mkdir -p "$BATS_TEST_TMPDIR/bin"

  cat > "$BATS_TEST_TMPDIR/bin/eza" <<'EOF'
#!/bin/sh
exit 0
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/eza"

  run env DOTFILES_PLATFORM=linux DOTFILES_EZA_ICONS=1 PATH="$BATS_TEST_TMPDIR/bin:/usr/bin:/bin" zsh -c "source .zshrc 2>$ZSHRC_STDERR; alias ls"
  [ "$status" -eq 0 ]
  [[ "$output" == *"ls='eza --icons'"* ]]
}

@test "zshrc sources cleanly without oh-my-zsh installed" {
  rm -rf "$BATS_TEST_TMPDIR/.oh-my-zsh"

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo ok"
  [ "$status" -eq 0 ]
  [ "$output" = "ok" ]

  run grep -F "oh-my-zsh.sh" "$ZSHRC_STDERR"
  [ "$status" -eq 1 ]
}

@test "Linux zsh profile does not require pyenv" {
  run env HOME="$HOME" PATH=/usr/bin:/bin zsh -c '
    source ./platforms/ubuntu/.zshrc 2>"$HOME/linux-zsh.err"
    printf "loaded\n"
  '

  [ "$status" -eq 0 ]
  [ "$output" = "loaded" ]
  run grep -F "pyenv" "$HOME/linux-zsh.err"
  [ "$status" -eq 1 ]
}

@test "zshrc loads custom functions" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; type mkcd"
  [[ "$output" == *"mkcd is a shell function"* ]]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; type ta"
  [[ "$output" == *"ta is a shell function"* ]]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; type _noarg_hl"
  [[ "$output" == *"_noarg_hl is a shell function"* ]]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; type nom"
  [[ "$output" == *"nom is a shell function"* ]]

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; type gemini"
  [[ "$output" == *"gemini is a shell function"* ]]
}

@test "zshrc replaces conflicting update and bbu aliases on reload" {
  run zsh -c "alias update='echo aliased'; alias bbu='echo aliased'; alias paneps='echo aliased'; alias e='echo aliased'; source .zshrc 2>$ZSHRC_STDERR; type update; type bbu; type paneps; type e"
  [ "$status" -eq 0 ]
  [[ "$output" == *"update is a shell function"* ]]
  [[ "$output" == *"bbu is a shell function"* ]]
  [[ "$output" == *"paneps is a shell function"* ]]
  [[ "$output" == *"e is a shell function"* ]]

  run grep -F "parse error" "$ZSHRC_STDERR"
  [ "$status" -eq 1 ]
}

@test "e attaches directly when Emacs server is already running" {
  local bin_dir="$BATS_TEST_TMPDIR/bin"
  local emacs_log="$BATS_TEST_TMPDIR/emacsclient.log"
  mkdir -p "$bin_dir"
  cat > "$bin_dir/emacsclient" <<EOF
#!/bin/sh
echo "emacsclient:\$*" >> "$emacs_log"
echo "emacsclient:\$*"
exit 0
EOF
  cat > "$bin_dir/launchctl" <<'EOF'
#!/bin/sh
echo "launchctl:$*"
exit 0
EOF
  chmod +x "$bin_dir/emacsclient" "$bin_dir/launchctl"

  run env DOTFILES_PLATFORM=macos BIN_DIR="$bin_dir" PATH="$bin_dir:/usr/bin:/bin" zsh -c 'source .zshrc 2>"$ZSHRC_STDERR"; PATH="$BIN_DIR:$PATH"; e notes.org'
  [ "$status" -eq 0 ]
  [[ "$output" == *"emacsclient:-nw notes.org"* ]]
  [[ "$output" != *"launchctl:"* ]]
  run cat "$emacs_log"
  [ "$status" -eq 0 ]
  [[ "$output" == *"emacsclient:-e t"* ]]
  [[ "$output" == *"emacsclient:-nw notes.org"* ]]
}

@test "macOS e kickstarts LaunchAgent and waits for socket on cold start" {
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

  run env DOTFILES_PLATFORM=macos BIN_DIR="$bin_dir" PATH="$bin_dir:/usr/bin:/bin" zsh -c 'source .zshrc 2>"$ZSHRC_STDERR"; PATH="$BIN_DIR:$PATH"; e file.txt'
  [ "$status" -eq 0 ]
  [[ "$output" == *"emacsclient:-nw file.txt"* ]]
  [[ "$output" != *"-a"* ]]
  run cat "$launchctl_log"
  [ "$status" -eq 0 ]
  [[ "$output" == *"launchctl:kickstart"* ]]
}

@test "macOS e restarts and reattaches when Spacemacs writes restart flag" {
  local bin_dir="$BATS_TEST_TMPDIR/bin"
  local cache_dir="$BATS_TEST_TMPDIR/cache"
  local ready_file="$BATS_TEST_TMPDIR/server.ready"
  local nw_count="$BATS_TEST_TMPDIR/nw.count"
  local launchctl_log="$BATS_TEST_TMPDIR/launchctl.log"
  mkdir -p "$bin_dir" "$cache_dir"
  : > "$ready_file"
  printf '0\n' > "$nw_count"

  cat > "$bin_dir/launchctl" <<EOF
#!/bin/sh
echo "launchctl:\$*" >> "$launchctl_log"
: > "$ready_file"
exit 0
EOF
  cat > "$bin_dir/emacsclient" <<EOF
#!/bin/sh
if [ "\$1" = "-e" ]; then
  [ -f "$ready_file" ] && exit 0
  exit 1
fi
count=\$(cat "$nw_count")
count=\$((count + 1))
printf '%s\n' "\$count" > "$nw_count"
if [ "\$count" -eq 1 ]; then
  mkdir -p "$cache_dir/dotfiles"
  : > "$cache_dir/dotfiles/emacs-restart"
  rm -f "$ready_file"
fi
exit 0
EOF
  chmod +x "$bin_dir/launchctl" "$bin_dir/emacsclient"

  run env DOTFILES_PLATFORM=macos XDG_CACHE_HOME="$cache_dir" BIN_DIR="$bin_dir" PATH="$bin_dir:/usr/bin:/bin" zsh -c 'source .zshrc 2>"$ZSHRC_STDERR"; PATH="$BIN_DIR:$PATH"; e file.txt'
  [ "$status" -eq 0 ]
  [ "$(cat "$nw_count")" = "2" ]
  [ ! -f "$cache_dir/dotfiles/emacs-restart" ]
  run cat "$launchctl_log"
  [ "$status" -eq 0 ]
  [[ "$output" == *"launchctl:kickstart"* ]]
}

@test "bbu fails clearly when brew is unavailable" {
  run env PATH="/usr/bin:/bin" zsh -c "DOTFILES_PLATFORM=linux source .zshrc 2>$ZSHRC_STDERR; bbu"
  [ "$status" -eq 1 ]
  [ "$output" = "brew not installed" ]
}

@test "bbu writes ignored snapshot instead of overwriting Brewfile profiles" {
  local bin_dir="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$bin_dir"

  cat > "$bin_dir/brew" <<'EOF'
#!/usr/bin/env bash
echo "$*" > "$BREW_ARGS_FILE"
exit 0
EOF
  chmod +x "$bin_dir/brew"

  run env PATH="$bin_dir:/usr/bin:/bin" BREW_ARGS_FILE="$BATS_TEST_TMPDIR/brew.args" zsh -c "DOTFILES_PLATFORM=linux source .zshrc 2>$ZSHRC_STDERR; bbu"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Brewfile.snapshot updated; move intentional entries into the appropriate Brewfile profile manually."* ]]

  run cat "$BATS_TEST_TMPDIR/brew.args"
  [ "$status" -eq 0 ]
  [[ "$output" == *"bundle dump --file=$PWD/Brewfile.snapshot --force"* ]]
  [[ "$output" != *"bundle dump --file=$PWD/Brewfile --force"* ]]
}

@test "macOS update disables Homebrew auto-update during upgrade" {
  local tmpdir="$BATS_TEST_TMPDIR/update-ok"
  mkdir -p "$tmpdir"
  run env DOTFILES_PLATFORM=macos TMPDIR="$tmpdir" CONDA_ROOT="$BATS_TEST_TMPDIR/no-conda" zsh -c '
    source .zshrc 2>$ZSHRC_STDERR
    sudo() {
      while [[ "$1" == -* ]]; do
        case "$1" in
          -p) shift 2 ;;
          -v) return 0 ;;
          *) shift ;;
        esac
      done
      "$@"
    }
    softwareupdate() { echo "softwareupdate:$*"; }
    brew() {
      echo "brew-${1}:askpass=${SUDO_ASKPASS:+set}"
      if [ "$1" = "upgrade" ]; then
        echo "brew-upgrade:auto-update=${HOMEBREW_NO_AUTO_UPDATE:-unset}"
      elif [ "$1" = "cleanup" ]; then
        local leftover
        leftover="$(find "'"$tmpdir"'" -maxdepth 1 -name "dotfiles-sudo.*" | wc -l | tr -d " ")"
        echo "brew-cleanup:leftover=$leftover"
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
  [[ "$output" == *"brew-cleanup:leftover=0"* ]]
}

@test "macOS update cleans up credentials on sudo failure and exits non-zero" {
  local tmpdir="$BATS_TEST_TMPDIR/update-tmp"
  mkdir -p "$tmpdir"
  run env DOTFILES_PLATFORM=macos TMPDIR="$tmpdir" CONDA_ROOT="$BATS_TEST_TMPDIR/no-conda" zsh -c '
    source .zshrc 2>$ZSHRC_STDERR
    sudo() { return 1; }
    update
  ' <<<'secret'
  [ "$status" -ne 0 ]
  [[ "$output" != *"Updates complete."* ]]
  [ -z "$(find "$tmpdir" -maxdepth 1 -name 'dotfiles-sudo.*')" ]
}

@test "macOS update preserves password whitespace and propagates softwareupdate failure" {
  local tmpdir="$BATS_TEST_TMPDIR/update-ws"
  mkdir -p "$tmpdir"
  run env DOTFILES_PLATFORM=macos TMPDIR="$tmpdir" CONDA_ROOT="$BATS_TEST_TMPDIR/no-conda" zsh -c '
    source .zshrc 2>$ZSHRC_STDERR
    sudo() {
      while [[ "$1" == -* ]]; do
        case "$1" in
          -v)
            local pw
            pw="$("$SUDO_ASKPASS")"
            echo "askpass-val:[$pw]"
            return 0
            ;;
          *) shift ;;
        esac
      done
      "$@"
    }
    softwareupdate() { return 1; }
    brew() { echo "brew:$1"; }
    update
  ' <<<'  my pass  '
  [ "$status" -ne 0 ]
  [[ "$output" == *"askpass-val:[  my pass  ]"* ]]
  [[ "$output" != *"Updates complete."* ]]
  [ -z "$(find "$tmpdir" -maxdepth 1 -name 'dotfiles-sudo.*')" ]
}

@test "macOS update updates conda, anaconda-navigator, and base packages after removing askpass" {
  local tmpdir="$BATS_TEST_TMPDIR/update-conda"
  local conda_root="$BATS_TEST_TMPDIR/anaconda3"
  mkdir -p "$tmpdir" "$conda_root/bin"

  cat > "$conda_root/bin/conda" <<EOF
#!/usr/bin/env bash
echo "conda:\$*"
echo "conda-askpass=\${SUDO_ASKPASS:+set}"
echo "conda-leftover=\$(find '$tmpdir' -maxdepth 1 -name 'dotfiles-sudo.*' | wc -l | tr -d ' ')"
if [ "\$1" = "list" ]; then
  echo "# packages in environment at $conda_root:"
  echo "anaconda-navigator        2.6.3                py312_0"
fi
EOF
  chmod +x "$conda_root/bin/conda"

  run env DOTFILES_PLATFORM=macos TMPDIR="$tmpdir" CONDA_ROOT="$conda_root" zsh -c '
    source .zshrc 2>$ZSHRC_STDERR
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
    brew() { echo "brew:${1}"; }
    update
  ' <<<'secret'
  [ "$status" -eq 0 ]
  [[ "$output" == *"conda:update -y -n base conda"* ]]
  [[ "$output" == *"conda:update -y -n base anaconda-navigator"* ]]
  [[ "$output" == *"conda:update -y -n base --all"* ]]
  [[ "$output" == *"conda-askpass="* ]]
  [[ "$output" != *"conda-askpass=set"* ]]
  [[ "$output" == *"conda-leftover=0"* ]]
  [[ "$output" == *"Updates complete."* ]]
}

@test "macOS update skips anaconda-navigator when absent and propagates conda failure" {
  local tmpdir="$BATS_TEST_TMPDIR/update-conda-fail"
  local conda_root="$BATS_TEST_TMPDIR/miniconda3"
  mkdir -p "$tmpdir" "$conda_root/bin"

  cat > "$conda_root/bin/conda" <<'EOF'
#!/usr/bin/env bash
echo "conda:$*"
if [ "$1" = "list" ]; then
  echo "# packages in environment at /tmp/miniconda3:"
  exit 0
fi
if [ "$*" = "update -y -n base --all" ]; then
  exit 1
fi
EOF
  chmod +x "$conda_root/bin/conda"

  run env DOTFILES_PLATFORM=macos TMPDIR="$tmpdir" CONDA_ROOT="$conda_root" zsh -c '
    source .zshrc 2>$ZSHRC_STDERR
    sudo() {
      while [[ "$1" == -* ]]; do
        case "$1" in
          -v) return 0 ;;
          *) shift ;;
        esac
      done
      "$@"
    }
    softwareupdate() { return 0; }
    brew() { return 0; }
    update
  ' <<<'secret'
  [ "$status" -ne 0 ]
  [[ "$output" == *"conda:update -y -n base conda"* ]]
  [[ "$output" != *"conda:update -y -n base anaconda-navigator"* ]]
  [[ "$output" == *"conda:update -y -n base --all"* ]]
  [[ "$output" != *"Updates complete."* ]]
}

@test "zshrc properly configures lazy-loaded NVM" {
  mkdir -p "$HOME/.nvm"
  printf '%s\n' '# nvm stub' > "$HOME/.nvm/nvm.sh"
  run env DOTFILES_DISABLE_FNM=1 zsh -c "source .zshrc 2>$ZSHRC_STDERR; which node"
  [ "$status" -eq 0 ]
  [[ "$output" == *"node ()"* ]]
  [[ "$output" == *"load_nvm"* ]]
}

@test "zshrc prefers fnm over nvm wrappers when fnm is installed" {
  local fnm_dir="$BATS_TEST_TMPDIR/fnm"
  mkdir -p "$fnm_dir" "$HOME/.nvm"
  printf '%s\n' '# nvm stub' > "$HOME/.nvm/nvm.sh"
  cat > "$fnm_dir/fnm" <<'EOF'
#!/bin/sh
if [ "$1" = "env" ]; then
  echo 'export FNM_ACTIVE=1'
fi
EOF
  chmod +x "$fnm_dir/fnm"

  run env FNM_PATH="$fnm_dir" zsh -c 'source .zshrc 2>"$ZSHRC_STDERR"; printf "fnm=%s\n" "${FNM_ACTIVE:-0}"; whence -w node || true'
  [ "$status" -eq 0 ]
  [[ "$output" == *"fnm=1"* ]]
  [[ "$output" != *"node: function"* ]]
}

@test "zshrc loads zsh-syntax-highlighting last on macOS and Linux" {
  run zsh -c 'DOTFILES_PLATFORM=macos source .zshrc 2>"$ZSHRC_STDERR"; print -r -- "${plugins[-3]} ${plugins[-2]} ${plugins[-1]}"'
  [ "$status" -eq 0 ]
  [ "$output" = "fzf-tab zsh-autosuggestions zsh-syntax-highlighting" ]

  run zsh -c 'DOTFILES_PLATFORM=linux source .zshrc 2>"$ZSHRC_STDERR"; print -r -- "${plugins[-3]} ${plugins[-2]} ${plugins[-1]}"'
  [ "$status" -eq 0 ]
  [ "$output" = "fzf-tab zsh-autosuggestions zsh-syntax-highlighting" ]
}

@test "zshrc properly configures lazy-loaded conda" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; which conda"
  [ -n "$output" ]
  [[ "$output" == *"conda ()"* ]]
  [[ "$output" == *"load_conda"* ]]
}

@test "macOS zshrc does not eagerly init conda" {
  run grep -F "conda shell.zsh hook" platforms/macos/.zshrc
  [ "$status" -eq 1 ]
}

@test "conda lazy-load does not run the Python hook at startup" {
  mkdir -p "$HOME/anaconda3/bin" "$HOME/anaconda3/etc/profile.d"
  cat > "$HOME/anaconda3/bin/conda" <<'EOF'
#!/bin/sh
echo "invoked $*" >> "${CONDA_PROBE:?}"
exit 1
EOF
  chmod +x "$HOME/anaconda3/bin/conda"
  printf '%s\n' 'conda() { echo "loaded-conda $*"; }' > "$HOME/anaconda3/etc/profile.d/conda.sh"

  run env CONDA_PROBE="$BATS_TEST_TMPDIR/conda.probe" zsh -c "source .zshrc 2>$ZSHRC_STDERR; conda env list"
  [ "$status" -eq 0 ]
  [ "$output" = "loaded-conda env list" ]
  [ ! -f "$BATS_TEST_TMPDIR/conda.probe" ]
}

@test "conda lazy-load does not shadow existing aliases" {
  run zsh -c "alias conda='echo aliased'; source .zshrc 2>$ZSHRC_STDERR; alias conda"
  [ "$status" -eq 0 ]
  [[ "$output" == *"='echo aliased'"* ]]
}

@test "macOS zshrc does not eagerly source juliaup completions" {
  run grep -F "juliaup/completions" platforms/macos/.zshrc
  [ "$status" -eq 1 ]
}

@test "zshrc lazy-loads juliaup completions" {
  mkdir -p "$HOME/.julia/juliaup/completions"
  printf '%s\n' 'echo "juliaup-comps-loaded" >> "$JULIAUP_PROBE"' > "$HOME/.julia/juliaup/completions/zsh.zsh"

  run env JULIAUP_PROBE="$BATS_TEST_TMPDIR/juliaup.probe" zsh -c "source .zshrc 2>$ZSHRC_STDERR; which juliaup"
  [ "$status" -eq 0 ]
  [[ "$output" == *"juliaup ()"* ]]
  [[ "$output" == *"load_juliaup_completions"* ]]
  [ ! -f "$BATS_TEST_TMPDIR/juliaup.probe" ]
}

@test "zshrc caches starship init when starship exists" {
  if ! command -v starship >/dev/null 2>&1; then
    skip "starship is not installed"
  fi

  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo ok"
  [ "$status" -eq 0 ]
  [ "$output" = "ok" ]
  [ -s "$HOME/.cache/dotfiles/starship.zsh" ]
}

@test "zshrc path contains basic directories" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo \$PATH"
  [ -n "$output" ]
  [[ "$output" == *".local/bin"* ]]

  run zsh -c "DOTFILES_PLATFORM=macos source .zshrc 2>$ZSHRC_STDERR; echo \$PATH"
  [[ "$output" == *"/opt/homebrew/bin"* ]]

  run env PATH="/usr/bin:/bin" zsh -c "DOTFILES_PLATFORM=linux source .zshrc 2>$ZSHRC_STDERR; echo \$PATH"
  [[ "$output" != /opt/homebrew/bin:* ]]
}

@test "zshrc prefers user-installed tools over Homebrew" {
  run env PATH="/usr/bin:/bin" zsh -c '
    DOTFILES_PLATFORM=macos source .zshrc 2>$ZSHRC_STDERR
    print -r -- "$path[(i)$HOME/.local/bin] $path[(i)/opt/homebrew/bin]"
  '

  [ "$status" -eq 0 ]
  local local_index="${output%% *}"
  local brew_index="${output##* }"
  [ "$local_index" -lt "$brew_index" ]
}

@test "zshrc loads platform-specific plugins" {
  run zsh -c "DOTFILES_PLATFORM=macos source .zshrc 2>$ZSHRC_STDERR; print -l -- \$plugins"
  [[ "$output" == *"brew"* ]]
  [[ "$output" == *"macos"* ]]

  run zsh -c "DOTFILES_PLATFORM=linux source .zshrc 2>$ZSHRC_STDERR; print -l -- \$plugins"
  [[ "$output" == *"sudo"* ]]
  [[ "$output" != *"macos"* ]]
}

@test "zshrc does not source oh-my-zsh.sh" {
  run grep -E 'source .+oh-my-zsh\.sh' shell/zsh/plugins.zsh
  [ "$status" -eq 1 ]
}

@test "zshrc enables case-insensitive path completion" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; zstyle -L ':completion:*' matcher-list"
  [ "$status" -eq 0 ]
  [[ "$output" == *'m:{[:lower:][:upper:]}={[:upper:][:lower:]}'* ]]
}

@test "zshrc enables complete_in_word for path completion" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; [[ -o complete_in_word ]] && print yes"
  [ "$status" -eq 0 ]
  [ "$output" = "yes" ]
}

@test "zshrc binds menuselect keys without error" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; echo ok"
  [ "$status" -eq 0 ]
  [ "$output" = "ok" ]
  run grep -F 'menuselect' "$ZSHRC_STDERR"
  [ "$status" -eq 1 ]
}

@test "zshrc keeps Oh My Zsh compfix enabled unless explicitly disabled" {
  run zsh -c "unset ZSH_DISABLE_COMPFIX DOTFILES_DISABLE_OMZ_COMPFIX; source .zshrc 2>$ZSHRC_STDERR; print -r -- \${ZSH_DISABLE_COMPFIX-unset}"
  [ "$status" -eq 0 ]
  [ "$output" = "unset" ]

  run zsh -c "DOTFILES_DISABLE_OMZ_COMPFIX=1 source .zshrc 2>$ZSHRC_STDERR; print -r -- \$ZSH_DISABLE_COMPFIX"
  [ "$status" -eq 0 ]
  [ "$output" = "true" ]
}

@test "zshrc remains a thin entrypoint" {
  local line_count
  line_count=$(wc -l < .zshrc | tr -d ' ')
  [ "$line_count" -le 15 ]

  run grep -c 'platforms/.*/.zshrc' .zshrc
  [ "$status" -eq 0 ]
  [ "$output" -eq 2 ]
}

@test "mkcd creates directory and changes into it" {
  local testdir="$BATS_TEST_TMPDIR/mkcd_test_dir"
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; mkcd '$testdir'; printf 'PWD:%s\n' \"\$PWD\""
  [ "$status" -eq 0 ]
  [ -d "$testdir" ]
  [[ "$output" == *"PWD:$testdir"* ]]
}

@test "_noarg_hl passes through exit code of wrapped command" {
  # Create a command that exits with code 42
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cat > "$BATS_TEST_TMPDIR/bin/failcmd" <<'EOF'
#!/bin/bash
exit 42
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/failcmd"

  # _noarg_hl with no args should pipe through bat; if bat not available
  # or not a tty, it falls through to command directly
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; _noarg_hl '$BATS_TEST_TMPDIR/bin/failcmd'"
  [ "$status" -eq 42 ]
}

@test "_noarg_hl passes through when args are given" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; _noarg_hl echo hello world"
  [ "$status" -eq 0 ]
  [ "$output" = "hello world" ]
}

@test "windows mount paths are drive letters only" {
  run bash -c '
    . ./shell/shared/platform.sh
    dotfiles_is_windows_mount_path /mnt/c || exit 1
    dotfiles_is_windows_mount_path /mnt/c/Users || exit 1
    if dotfiles_is_windows_mount_path /mnt/wsl; then exit 1; fi
    if dotfiles_is_windows_mount_path /mnt/data; then exit 1; fi
    if dotfiles_is_windows_mount_path /home; then exit 1; fi
  '
  [ "$status" -eq 0 ]
}

@test "paneps reads the terminal when called" {
  run zsh -c "source .zshrc 2>$ZSHRC_STDERR; whence -w paneps"
  [ "$status" -eq 0 ]
  [[ "$output" == "paneps: function" ]]
}

@test "NVM lazy-load does not shadow existing aliases" {
  mkdir -p "$HOME/.nvm"
  printf '%s\n' '# nvm stub' > "$HOME/.nvm/nvm.sh"
  # Pre-define an alias for node, then source zshrc — the guard should skip it
  run env DOTFILES_DISABLE_FNM=1 zsh -c "alias node='echo aliased'; source .zshrc 2>$ZSHRC_STDERR; alias node"
  [ "$status" -eq 0 ]
  [[ "$output" == *"='echo aliased'"* ]]
}

@test "zshrc registers terminal mode reset precmd hook" {
  run zsh -c '
    source .zshrc 2>/dev/null
    source .zshrc 2>/dev/null
    print -r -- "${#precmd_functions[(R)_dotfiles_reset_terminal_modes]}"
    print -r -- "${precmd_functions[(r)_dotfiles_reset_terminal_modes]}"
  '
  [ "$status" -eq 0 ]
  [[ "$output" == *"_dotfiles_reset_terminal_modes"* ]]
}
