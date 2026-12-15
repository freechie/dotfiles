case ":$PATH:" in
    *:/opt/homebrew/bin:*) ;;
    *) export PATH="/opt/homebrew/bin:$PATH" ;;
esac

alias icloud='cd ~/Library/Mobile\ Documents/com~apple~CloudDocs'

update() {
    # One password covers softwareupdate and later Homebrew sudo via an
    # in-memory sudo ticket keepalive, without writing the password to disk.
    (
        local password keepalive_pid="" status_code=0 brew_status=0 conda_status=0
        cleanup() {
            if [[ -n "$keepalive_pid" ]]; then
                kill "$keepalive_pid" 2>/dev/null || true
                wait "$keepalive_pid" 2>/dev/null || true
                keepalive_pid=""
            fi
        }
        trap 'cleanup' EXIT
        trap 'cleanup; exit 130' INT
        trap 'cleanup; exit 143' TERM

        IFS= read -rs -p "Password: " password || exit 1
        echo

        printf '%s\n' "$password" | sudo -S -p '' -v || exit 1
        (
            while true; do
                sleep 50
                sudo -n true 2>/dev/null || exit 0
            done
        ) </dev/null >/dev/null 2>&1 &
        keepalive_pid=$!

        printf '%s\n' "$password" \
            | sudo -n softwareupdate -i -a --agree-to-license --user "$USER" --stdinpass \
            || status_code=$?
        unset password

        if command -v brew >/dev/null 2>&1; then
            if brew update; then
                HOMEBREW_NO_AUTO_UPDATE=1 brew upgrade || brew_status=$?
            else
                brew_status=$?
            fi
        fi

        cleanup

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
