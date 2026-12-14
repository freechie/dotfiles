dotfiles_platform() {
    if [ -n "${DOTFILES_PLATFORM:-}" ]; then
        printf '%s\n' "$DOTFILES_PLATFORM"
        return
    fi

    case "$(uname -s)" in
        Darwin) printf '%s\n' "macos" ;;
        Linux) printf '%s\n' "linux" ;;
        *) printf '%s\n' "unknown" ;;
    esac
}

dotfiles_is_macos() {
    [ "$(dotfiles_platform)" = "macos" ]
}

dotfiles_is_linux() {
    [ "$(dotfiles_platform)" = "linux" ]
}

dotfiles_is_wsl() {
    if ! dotfiles_is_linux; then
        return 1
    fi

    if [ -n "${WSL_DISTRO_NAME:-}" ] || [ -n "${WSL_INTEROP:-}" ]; then
        return 0
    fi

    case "$(uname -r 2>/dev/null)" in
        *[Mm]icrosoft* ) return 0 ;;
    esac

    return 1
}

dotfiles_is_windows_mount_path() {
    # WSL Windows drives are /mnt/<letter>. Leave other /mnt paths alone.
    case "${1:-$PWD}" in
        /mnt/[a-zA-Z]|/mnt/[a-zA-Z]/*) return 0 ;;
        *) return 1 ;;
    esac
}

dotfiles_use_eza_icons() {
    if [ -n "${DOTFILES_EZA_ICONS:-}" ]; then
        case "$DOTFILES_EZA_ICONS" in
            1|true|TRUE|yes|YES|on|ON) return 0 ;;
            0|false|FALSE|no|NO|off|OFF) return 1 ;;
        esac
    fi

    dotfiles_is_macos
}

dotfiles_read_interface_style() {
    if [ -n "${DOTFILES_INTERFACE_STYLE:-}" ]; then
        printf '%s\n' "$DOTFILES_INTERFACE_STYLE"
        return
    fi

    if dotfiles_is_macos && command -v defaults >/dev/null 2>&1; then
        local style
        style="$(defaults read -g AppleInterfaceStyle 2>/dev/null || printf '%s' "Light")"
        if [ "$style" = "Dark" ]; then
            printf '%s\n' "Dark"
        else
            printf '%s\n' "Light"
        fi
        return
    fi

    if [ -n "${APPLE_INTERFACE_STYLE:-}" ]; then
        printf '%s\n' "$APPLE_INTERFACE_STYLE"
    else
        printf '%s\n' "Light"
    fi
}

dotfiles_bat_theme() {
    if [ "${1:-Light}" = "Dark" ]; then
        printf '%s\n' "OneHalfDark"
    else
        printf '%s\n' "OneHalfLight"
    fi
}

dotfiles_nom_config_path() {
    if dotfiles_is_linux; then
        printf '%s\n' "$HOME/.config/nom/config.yml"
    else
        printf '%s\n' "$HOME/Library/Application Support/nom/config.yml"
    fi
}

dotfiles_ghostty_config_dir() {
    if dotfiles_is_macos; then
        printf '%s\n' "$HOME/Library/Application Support/com.mitchellh.ghostty"
        return
    fi

    if dotfiles_is_linux; then
        printf '%s\n' "$HOME/.config/ghostty"
        return
    fi

    return 1
}

dotfiles_ghostty_config_target() {
    local config_dir
    config_dir="$(dotfiles_ghostty_config_dir)" || return 1
    printf '%s\n' "$config_dir/config"
}

dotfiles_find_conda() {
    if [ -n "${CONDA_EXE:-}" ]; then
        if [ -x "$CONDA_EXE" ]; then
            printf '%s\n' "$CONDA_EXE"
            return 0
        fi
        return 1
    fi

    if [ -n "${CONDA_ROOT:-}" ]; then
        if [ -x "$CONDA_ROOT/bin/conda" ]; then
            printf '%s\n' "$CONDA_ROOT/bin/conda"
            return 0
        fi
        return 1
    fi

    local candidate
    for candidate in \
        "$HOME/anaconda3/bin/conda" \
        "/opt/anaconda3/bin/conda" \
        "$HOME/miniconda3/bin/conda" \
        "$HOME/miniforge3/bin/conda" \
        "$HOME/mambaforge/bin/conda"
    do
        if [ -x "$candidate" ]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done

    candidate=""
    if [ -n "${ZSH_VERSION:-}" ]; then
        candidate="$(whence -p conda 2>/dev/null || true)"
    elif [ -n "${BASH_VERSION:-}" ]; then
        candidate="$(type -P conda 2>/dev/null || true)"
    fi
    if [ -n "$candidate" ] && [ -x "$candidate" ]; then
        printf '%s\n' "$candidate"
        return 0
    fi

    return 1
}

dotfiles_update_conda() {
    local conda_bin
    conda_bin="$(dotfiles_find_conda)" || return 0

    echo "Updating Conda (base)..."
    "$conda_bin" update -y -n base conda || return $?

    if "$conda_bin" list -n base '^anaconda-navigator$' 2>/dev/null \
        | awk '$1 == "anaconda-navigator" { found = 1 } END { exit !found }'; then
        echo "Updating Anaconda Navigator..."
        "$conda_bin" update -y -n base anaconda-navigator || return $?
    fi

    echo "Updating Conda base packages..."
    "$conda_bin" update -y -n base --all || return $?
}

dotfiles_emacs_start_macos_daemon() {
    local label="${1:-Starting Spacemacs daemon...}"
    local formula="${DOTFILES_EMACS_PLUS_FORMULA:-emacs-plus@31}"
    local uid started=0 tries=0
    uid="$(id -u)"

    if command -v launchctl >/dev/null 2>&1 \
        && { launchctl kickstart "gui/$uid/sh.brew.$formula" >/dev/null 2>&1 \
             || launchctl kickstart "gui/$uid/homebrew.mxcl.$formula" >/dev/null 2>&1; }; then
        started=1
    elif command -v brew >/dev/null 2>&1 \
        && brew list --formula "$formula" >/dev/null 2>&1; then
        if brew services start "$formula" >/dev/null 2>&1; then
            started=1
        fi
    fi

    if [ "$started" -ne 1 ]; then
        return 1
    fi

    if [ -t 2 ]; then
        printf '%s' "$label" >&2
    fi
    while [ "$tries" -lt 300 ]; do
        if emacsclient -e t >/dev/null 2>&1; then
            if [ -t 2 ]; then
                printf '\r\033[2K' >&2
            fi
            return 0
        fi
        case "$tries" in
            2|4|6|10|20|*[0])
                if [ "$tries" -gt 0 ] && command -v launchctl >/dev/null 2>&1; then
                    launchctl kickstart "gui/$uid/sh.brew.$formula" >/dev/null 2>&1 \
                        || launchctl kickstart "gui/$uid/homebrew.mxcl.$formula" >/dev/null 2>&1 \
                        || true
                fi
                ;;
        esac
        sleep 0.05
        tries=$((tries + 1))
    done
    if [ -t 2 ]; then
        printf '\n' >&2
    fi
    return 1
}

dotfiles_emacs_client() {
    local restart_flag="${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles/emacs-restart"
    local status_code=0 wait_tries=0

    while true; do
        rm -f "$restart_flag"

        if emacsclient -e t >/dev/null 2>&1; then
            emacsclient -nw "$@"
            status_code=$?
        elif dotfiles_is_macos && dotfiles_emacs_start_macos_daemon "Starting Spacemacs daemon..."; then
            emacsclient -nw "$@"
            status_code=$?
        else
            emacsclient -nw -a "" "$@"
            status_code=$?
        fi

        if [ ! -f "$restart_flag" ]; then
            return "$status_code"
        fi

        rm -f "$restart_flag"
        wait_tries=0
        while [ "$wait_tries" -lt 50 ] && emacsclient -e t >/dev/null 2>&1; do
            sleep 0.05
            wait_tries=$((wait_tries + 1))
        done
        sleep 0.05

        if dotfiles_is_macos; then
            dotfiles_emacs_start_macos_daemon "Restarting Spacemacs daemon..." || true
        fi
    done
}
