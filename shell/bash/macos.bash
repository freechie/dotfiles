case ":$PATH:" in
    *:/opt/homebrew/bin:*) ;;
    *) export PATH="/opt/homebrew/bin:$PATH" ;;
esac

alias icloud='cd ~/Library/Mobile\ Documents/com~apple~CloudDocs'

update() {
    # One password covers softwareupdate and later Homebrew sudo. Homebrew
    # runs sudo with stdin closed, so a normal sudo ticket is not reused.
    (
        umask 077
        local tmp_dir secret askpass password status_code=0 brew_status=0 conda_status=0
        tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-sudo.XXXXXX")" || exit 1
        trap 'rm -rf "$tmp_dir"' EXIT
        trap 'rm -rf "$tmp_dir"; exit 130' INT
        trap 'rm -rf "$tmp_dir"; exit 143' TERM

        IFS= read -rs -p "Password: " password || exit 1
        echo

        secret="$tmp_dir/secret"
        askpass="$tmp_dir/askpass"
        printf '%s\n' "$password" > "$secret" || exit 1
        cat > "$askpass" <<'EOF'
#!/bin/sh
exec cat "$(dirname "$0")/secret"
EOF
        chmod 700 "$askpass" || exit 1

        SUDO_ASKPASS="$askpass" sudo -A -v || exit 1
        printf '%s\n' "$password" \
            | SUDO_ASKPASS="$askpass" sudo -A softwareupdate -i -a --agree-to-license --user "$USER" --stdinpass \
            || status_code=$?
        unset password

        if command -v brew >/dev/null 2>&1; then
            if brew update; then
                SUDO_ASKPASS="$askpass" HOMEBREW_NO_AUTO_UPDATE=1 brew upgrade || brew_status=$?
            else
                brew_status=$?
            fi
        fi

        rm -rf "$tmp_dir"

        if command -v brew >/dev/null 2>&1 && [[ "$brew_status" -eq 0 ]]; then
            brew cleanup || brew_status=$?
        fi

        if [[ "$status_code" -eq 0 && "$brew_status" -ne 0 ]]; then
            status_code=$brew_status
        fi

        dotfiles_update_conda || conda_status=$?
        if [[ "$status_code" -eq 0 && "$conda_status" -ne 0 ]]; then
            status_code=$conda_status
        fi

        if [[ "$status_code" -ne 0 ]]; then
            echo "Updates failed (exit $status_code)." >&2
            exit "$status_code"
        fi
        echo "Updates complete."
    )
}
