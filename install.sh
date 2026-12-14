#!/usr/bin/env bash

set -euo pipefail

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck disable=SC1091
. "$dir/shell/shared/platform.sh"
# shellcheck disable=SC1091
. "$dir/config/toolchain.sh"

DRY_RUN=""
SKIP_DEPS=""
timestamp="$(date +%Y%m%d_%H%M%S)"
olddir="$HOME/dotfiles_backup_$timestamp"
link_specs=()
install_error_labels=()
install_error_logs=()
install_error_dir=""

run_deferred_error_step() {
    local label="$1"
    local log_file status
    shift

    if [[ -n "$DRY_RUN" ]]; then
        "$@"
        return
    fi

    if [[ -z "$install_error_dir" ]]; then
        install_error_dir="$(mktemp -d)"
    fi
    log_file="$install_error_dir/step-${#install_error_logs[@]}.log"

    if "$@" >"$log_file" 2>&1; then
        cat "$log_file"
        rm -f "$log_file"
        return
    else
        status=$?
    fi

    install_error_labels+=("$label (exit $status)")
    install_error_logs+=("$log_file")
    echo "$label failed; details will be shown in the Errors section."
}

print_install_error_summary() {
    local index

    if [[ ${#install_error_logs[@]} -eq 0 ]]; then
        return 0
    fi

    printf '\n==================================================\n'
    printf 'Errors\n'
    printf '==================================================\n'
    for index in "${!install_error_logs[@]}"; do
        printf '\n[%s]\n' "${install_error_labels[$index]}"
        cat "${install_error_logs[$index]}"
    done
    printf '\n==================================================\n'
    printf '%d step(s) failed.\n' "${#install_error_logs[@]}"
    return 1
}

cleanup_install_error_logs() {
    if [[ -n "$install_error_dir" ]]; then
        rm -rf "$install_error_dir"
        install_error_dir=""
    fi
}

trap cleanup_install_error_logs EXIT

run_cmd() {
    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: $*"
    else
        "$@"
    fi
}

is_homebrew_cellar_lock_output() {
    local output="$1"

    [[ "$output" == *"has already locked"* && "$output" == *"/Cellar/"* ]]
}

run_brew_bundle_install() {
    local brewfile="$1"
    local max_attempts="${DOTFILES_BREW_BUNDLE_RETRIES:-3}"
    local retry_delay="${DOTFILES_BREW_BUNDLE_RETRY_DELAY_SECONDS:-30}"
    local attempt=1
    local output status

    if [[ -n "$DRY_RUN" ]]; then
        run_cmd brew bundle install --file="$brewfile" --no-upgrade --jobs=1
        return
    fi

    while true; do
        if output="$(brew bundle install --file="$brewfile" --no-upgrade --jobs=1 2>&1)"; then
            if [[ -n "$output" ]]; then
                printf '%s\n' "$output"
            fi
            return 0
        else
            status=$?
        fi

        if [[ -n "$output" ]]; then
            printf '%s\n' "$output"
        fi

        if (( attempt >= max_attempts )) || ! is_homebrew_cellar_lock_output "$output"; then
            return "$status"
        fi

        printf 'Homebrew Cellar lock detected; retrying brew bundle install (%d/%d) in %s seconds...\n' \
            "$attempt" "$max_attempts" "$retry_delay"
        sleep "$retry_delay"
        attempt=$((attempt + 1))
    done
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --dry-run|-n)
                DRY_RUN=1
                ;;
            --skip-deps)
                SKIP_DEPS=1
                ;;
            *)
                echo "Unknown option: $1" >&2
                exit 1
                ;;
        esac
        shift
    done
}

platform_label() {
    case "$(dotfiles_platform)" in
        macos) printf '%s\n' "macOS" ;;
        linux) printf '%s\n' "Linux" ;;
        *) printf '%s\n' "unknown platform" ;;
    esac
}

validate_platform() {
    local platform
    platform="$(dotfiles_platform)"

    case "$platform" in
        macos|linux) return 0 ;;
        *)
            echo "Unsupported platform: $platform" >&2
            echo "Supported platforms are macOS and Linux." >&2
            return 1
            ;;
    esac
}

print_linux_package_workaround() {
    local apt_packages
    apt_packages="$(dotfiles_join_by ' ' "${DOTFILES_APT_PACKAGES[@]}")"

    echo "Ubuntu package install command:"
    echo "  sudo apt-get update && sudo apt-get install -y $apt_packages"
    echo "Pinned Neovim $DOTFILES_NEOVIM_LINUX_VERSION is installed separately from upstream into ~/.local."
    echo "Rustup is installed separately into ~/.cargo for Rust-based Neovim plugins."
    echo "tree-sitter-cli is installed separately via Cargo."
    echo "If you are not on Ubuntu or Debian, install equivalent packages manually."
}

should_manage_dependencies() {
    [[ -z "$SKIP_DEPS" ]]
}

is_ci_smoke_install() {
    [[ "${DOTFILES_CI_SMOKE_INSTALL:-}" == "1" ]]
}

skip_ci_smoke() {
    if is_ci_smoke_install; then
        echo "Skipping $1: CI smoke mode."
        return 0
    fi
    return 1
}

npm_install_global() {
    local package="$1"
    local npm_prefix="$HOME/.local"

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: npm install -g --prefix $npm_prefix $package"
        return
    fi

    mkdir -p "$npm_prefix"
    npm install -g --prefix "$npm_prefix" "$package"
}

should_force_nvim_bootstrap() {
    [[ "${DOTFILES_FORCE_NVIM_BOOTSTRAP:-}" == "1" ]]
}

confirm_proceed() {
    local step=1

    echo "--------------------------------------------------"
    echo "Detected platform: $(platform_label)"
    echo "This script will:"
    echo "$step. Backup existing dotfiles to $olddir."
    ((step++))
    echo "$step. Create symlinks for zsh, tmux, nvim, etc."
    if dotfiles_is_macos; then
        echo "   Stage Rectangle Pro config for its next launch."
    fi
    ((step++))
    if should_manage_dependencies; then
        if dotfiles_is_macos; then
            echo "$step. Install Homebrew (if missing)."
            ((step++))
            echo "$step. Install macOS dependencies via 'brew bundle' from Brewfile."
        elif dotfiles_is_linux; then
            echo "$step. Skip Homebrew on Linux."
            ((step++))
            echo "$step. Install dependencies via Ubuntu apt."
            ((step++))
            echo "$step. Install pinned Neovim release from upstream."
        else
            echo "$step. Skip dependency installation."
        fi
    else
        echo "$step. Skip dependency installation."
    fi
    ((step++))
    echo "$step. Set default shell to zsh when available."
    ((step++))
    echo "$step. Install Oh My Zsh and shell plugins."
    ((step++))
    echo "$step. Install Neovim host providers and runtime helpers."
    ((step++))
    echo "$step. Install Tmux Plugin Manager (TPM)."
    ((step++))
    echo "$step. Install Spacemacs and copy Emacs.app into /Applications when emacs-plus is present."
    ((step++))
    echo "$step. Bootstrap Neovim plugins, parsers, and Mason tooling."
    echo "--------------------------------------------------"

    if [[ -n "$DRY_RUN" ]]; then
        echo "Running in dry-run mode (no changes will be made)."
        return
    fi

    read -r -p "Do you want to proceed? (y/n) " REPLY
    echo
    if [[ ! "$REPLY" =~ ^[Yy]$ ]]; then
        echo "Installation aborted."
        exit 1
    fi
}

run_downloaded_script() {
    local label="$1"
    local url="$2"
    local expected_sha256="$3"
    local interpreter="$4"
    local temp_dir script_path status
    shift 4

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: download $url, verify sha256 $expected_sha256, and run $interpreter $* ($label)"
        return
    fi

    temp_dir="$(mktemp -d)"
    script_path="$temp_dir/install.sh"

    status=0
    download_verified_file "$label" "$url" "$script_path" "$expected_sha256" || status=$?
    if [[ "$status" -eq 0 ]]; then
        "$interpreter" "$script_path" "$@" || status=$?
    fi

    rm -rf "$temp_dir"
    return "$status"
}

sha256_file() {
    local file_path="$1"

    if command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$file_path" | awk '{ print $1 }'
        return
    fi

    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$file_path" | awk '{ print $1 }'
        return
    fi

    echo "No SHA256 tool found. Install shasum or sha256sum." >&2
    return 1
}

verify_sha256() {
    local label="$1"
    local file_path="$2"
    local expected_sha256="$3"
    local actual_sha256

    actual_sha256="$(sha256_file "$file_path")"
    if [[ "$actual_sha256" != "$expected_sha256" ]]; then
        echo "SHA256 mismatch for $label." >&2
        echo "Expected: $expected_sha256" >&2
        echo "Actual:   $actual_sha256" >&2
        return 1
    fi
}

download_verified_file() {
    local label="$1"
    local url="$2"
    local output_path="$3"
    local expected_sha256="$4"
    local retries="${DOTFILES_DOWNLOAD_RETRIES:-3}"
    local retry_delay="${DOTFILES_DOWNLOAD_RETRY_DELAY_SECONDS:-2}"

    curl -fsSL "$url" -o "$output_path" \
        --retry "$retries" \
        --retry-delay "$retry_delay" \
        --retry-all-errors \
        --connect-timeout 20
    verify_sha256 "$label" "$output_path" "$expected_sha256"
}

prepare_backup_dir() {
    echo "Creating backup directory at $olddir"
    run_cmd mkdir -p "$olddir"
}

warn_if_lldb_missing() {
    if ! dotfiles_is_macos; then
        return
    fi

    if ! command -v lldb >/dev/null 2>&1; then
        echo "---------------------------------------------------------------------"
        echo "WARNING: 'lldb' command not found."
        echo "CodeLLDB requires LLDB to be installed on your system."
        echo "Please install the Xcode Command Line Tools by running:"
        echo ""
        echo "    xcode-select --install"
        echo ""
        echo "Continuing without CodeLLDB support."
        echo "---------------------------------------------------------------------"
        return
    fi

    echo "LLDB is already installed."
}

configure_brew_shellenv() {
    if dotfiles_is_macos; then
        if [[ -d /opt/homebrew ]]; then
            if [[ -n "$DRY_RUN" ]]; then
                echo "DRY RUN: eval \"\$(/opt/homebrew/bin/brew shellenv)\""
            else
                eval "$(/opt/homebrew/bin/brew shellenv)"
            fi
        elif [[ -d /usr/local/Homebrew ]]; then
            if [[ -n "$DRY_RUN" ]]; then
                echo "DRY RUN: eval \"\$(/usr/local/bin/brew shellenv)\""
            else
                eval "$(/usr/local/bin/brew shellenv)"
            fi
        fi
        return
    fi

}

ensure_homebrew() {
    local install_url

    if dotfiles_is_linux; then
        echo "Skipping Homebrew on Linux."
        return
    fi

    if command -v brew >/dev/null 2>&1; then
        echo "Homebrew is already installed."
        return
    fi

    echo "Homebrew not found. Installing..."
    install_url="https://raw.githubusercontent.com/Homebrew/install/${DOTFILES_HOMEBREW_INSTALL_COMMIT}/install.sh"
    run_downloaded_script "Homebrew installer" "$install_url" "$DOTFILES_HOMEBREW_INSTALL_SHA256" /bin/bash
    configure_brew_shellenv
}

run_with_optional_sudo() {
    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: $*"
        return
    fi

    if [[ "${EUID:-$(id -u)}" -ne 0 ]] && command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        "$@"
    fi
}

install_linux_dependencies() {
    if ! command -v apt-get >/dev/null 2>&1; then
        echo "Ubuntu-focused setup: apt-get not found."
        echo "Install equivalent packages manually on your distro."
        exit 1
    fi

    print_linux_package_workaround
    run_with_optional_sudo apt-get update
    run_with_optional_sudo apt-get install -y "${DOTFILES_APT_PACKAGES[@]}"
}

linux_neovim_arch() {
    case "$(uname -m)" in
        x86_64|amd64) printf '%s\n' "x86_64" ;;
        aarch64|arm64) printf '%s\n' "arm64" ;;
        *)
            echo "Unsupported Linux architecture for upstream Neovim tarball: $(uname -m)" >&2
            return 1
            ;;
    esac
}

current_nvim_version() {
    if ! command -v nvim >/dev/null 2>&1; then
        return 1
    fi

    NVIM_LOG_FILE=/dev/null nvim --version 2>/dev/null | awk 'NR==1 { gsub(/^v/, "", $2); print $2 }'
}

version_ge() {
    dotfiles_version_ge "$1" "$2"
}

install_latest_neovim_linux() {
    local desired_version="${NVIM_LINUX_VERSION:-stable}"
    local arch archive_name archive_url temp_dir archive_path extracted_dir install_dir current_version expected_sha256 version_label status

    if ! dotfiles_is_linux; then
        return
    fi

    arch="$(linux_neovim_arch)" || exit 1
    archive_name="nvim-linux-${arch}.tar.gz"
    if [[ "$desired_version" == "stable" ]]; then
        version_label="$DOTFILES_NEOVIM_LINUX_VERSION"
        expected_sha256="$(dotfiles_neovim_linux_sha256_for_arch "$arch")"
        archive_url="https://github.com/neovim/neovim/releases/download/v${version_label}/$archive_name"
        install_dir="$HOME/.local/opt/nvim-stable"
        echo "Installing pinned Neovim $version_label from upstream release ($archive_name)..."
    else
        current_version="$(current_nvim_version || true)"
        if [[ -n "$current_version" ]] && version_ge "$current_version" "$desired_version"; then
            echo "Neovim $current_version already satisfies Linux target version $desired_version."
            return
        fi

        version_label="$desired_version"
        if [[ "$desired_version" == "$DOTFILES_NEOVIM_LINUX_VERSION" ]]; then
            expected_sha256="$(dotfiles_neovim_linux_sha256_for_arch "$arch")"
        elif [[ -n "${NVIM_LINUX_SHA256:-}" ]]; then
            expected_sha256="$NVIM_LINUX_SHA256"
        else
            echo "NVIM_LINUX_VERSION=$desired_version requires NVIM_LINUX_SHA256 for verified install." >&2
            exit 1
        fi

        archive_url="https://github.com/neovim/neovim/releases/download/v${desired_version}/$archive_name"
        install_dir="$HOME/.local/opt/nvim-${desired_version}"
        echo "Installing Neovim $desired_version from upstream release ($archive_name)..."
    fi

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: download $archive_url"
        echo "DRY RUN: verify sha256 $expected_sha256 for Neovim $version_label"
        echo "DRY RUN: extract archive into $install_dir"
        echo "DRY RUN: symlink $HOME/.local/bin/nvim -> $install_dir/bin/nvim"
        return
    fi

    temp_dir="$(mktemp -d)"
    archive_path="$temp_dir/$archive_name"
    extracted_dir="$temp_dir/extracted"

    status=0
    mkdir -p "$extracted_dir" "$HOME/.local/bin" "$(dirname "$install_dir")" || status=$?
    if [[ "$status" -eq 0 ]]; then
        download_verified_file "Neovim $version_label" "$archive_url" "$archive_path" "$expected_sha256" || status=$?
    fi
    if [[ "$status" -eq 0 ]]; then
        tar -xzf "$archive_path" -C "$extracted_dir" || status=$?
    fi
    if [[ "$status" -eq 0 ]]; then
        rm -rf "$install_dir" || status=$?
    fi
    if [[ "$status" -eq 0 ]]; then
        mv "$extracted_dir/nvim-linux-${arch}" "$install_dir" || status=$?
    fi
    if [[ "$status" -eq 0 ]]; then
        ln -snf "$install_dir/bin/nvim" "$HOME/.local/bin/nvim" || status=$?
    fi

    rm -rf "$temp_dir"
    return "$status"
}

install_starship() {
    local arch target expected_sha256 archive_name archive_url temp_dir archive_path extracted_dir status

    if ! dotfiles_is_linux; then
        return
    fi

    if skip_ci_smoke "starship install"; then
        return
    fi

    run_cmd mkdir -p "$HOME/.local/bin"

    if command -v starship >/dev/null 2>&1; then
        echo "starship is already installed."
        return
    fi

    arch="$(linux_neovim_arch)" || exit 1
    target="$(dotfiles_starship_target_for_arch "$arch")"
    expected_sha256="$(dotfiles_starship_sha256_for_target "$target")"
    archive_name="starship-${target}.tar.gz"
    archive_url="https://github.com/starship/starship/releases/download/v${DOTFILES_STARSHIP_VERSION}/${archive_name}"

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: download $archive_url"
        echo "DRY RUN: verify sha256 $expected_sha256 for starship $DOTFILES_STARSHIP_VERSION"
        echo "DRY RUN: install starship into $HOME/.local/bin/starship"
        return
    fi

    echo "Installing starship $DOTFILES_STARSHIP_VERSION..."
    temp_dir="$(mktemp -d)"
    archive_path="$temp_dir/$archive_name"
    extracted_dir="$temp_dir/extracted"

    status=0
    mkdir -p "$extracted_dir" "$HOME/.local/bin" || status=$?
    if [[ "$status" -eq 0 ]]; then
        download_verified_file "starship $DOTFILES_STARSHIP_VERSION" "$archive_url" "$archive_path" "$expected_sha256" || status=$?
    fi
    if [[ "$status" -eq 0 ]]; then
        tar -xzf "$archive_path" -C "$extracted_dir" || status=$?
    fi
    if [[ "$status" -eq 0 ]]; then
        mv "$extracted_dir/starship" "$HOME/.local/bin/starship" || status=$?
    fi
    if [[ "$status" -eq 0 ]]; then
        chmod 0755 "$HOME/.local/bin/starship" || status=$?
    fi

    rm -rf "$temp_dir"
    return "$status"
}

install_rustup() {
    local arch target expected_sha256 rustup_url temp_dir rustup_init status

    if ! dotfiles_is_linux; then
        return
    fi

    if skip_ci_smoke "rustup install"; then
        return
    fi

    if command -v rustup >/dev/null 2>&1; then
        echo "rustup is already installed."
        return
    fi

    arch="$(linux_neovim_arch)" || exit 1
    target="$(dotfiles_rustup_target_for_arch "$arch")"
    expected_sha256="$(dotfiles_rustup_sha256_for_target "$target")"
    rustup_url="https://static.rust-lang.org/rustup/archive/${DOTFILES_RUSTUP_VERSION}/${target}/rustup-init"

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: download $rustup_url"
        echo "DRY RUN: verify sha256 $expected_sha256 for rustup $DOTFILES_RUSTUP_VERSION"
        echo "DRY RUN: run rustup-init -y --profile minimal"
        return
    fi

    echo "Installing rustup $DOTFILES_RUSTUP_VERSION..."
    temp_dir="$(mktemp -d)"
    rustup_init="$temp_dir/rustup-init"

    status=0
    download_verified_file "rustup $DOTFILES_RUSTUP_VERSION" "$rustup_url" "$rustup_init" "$expected_sha256" || status=$?
    if [[ "$status" -eq 0 ]]; then
        chmod 0755 "$rustup_init" || status=$?
    fi
    if [[ "$status" -eq 0 ]]; then
        "$rustup_init" -y --profile minimal || status=$?
    fi

    rm -rf "$temp_dir"
    return "$status"
}

install_tree_sitter_cli() {
    local cargo_root="$HOME/.local"
    local installed_version=""
    local pinned_binary="$cargo_root/bin/tree-sitter"

    if skip_ci_smoke "tree-sitter-cli install"; then
        return
    fi

    if command -v tree-sitter >/dev/null 2>&1; then
        installed_version="$(tree-sitter --version 2>/dev/null | awk '{ print $2 }')"
    fi

    if [[ "$installed_version" == "$DOTFILES_TREE_SITTER_CLI_VERSION" ]]; then
        echo "tree-sitter-cli $DOTFILES_TREE_SITTER_CLI_VERSION is already installed."
        return 0
    fi

    if ! command -v cargo >/dev/null 2>&1; then
        echo "Skipping tree-sitter-cli install: cargo not found."
        return 0
    fi

    if [[ -n "$installed_version" ]]; then
        echo "Replacing incompatible tree-sitter-cli $installed_version."
    fi

    echo "Installing tree-sitter-cli $DOTFILES_TREE_SITTER_CLI_VERSION via cargo..."
    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: cargo install --locked --force --root $cargo_root --version $DOTFILES_TREE_SITTER_CLI_VERSION tree-sitter-cli"
        return
    fi

    mkdir -p "$cargo_root"
    cargo install --locked --force --root "$cargo_root" --version "$DOTFILES_TREE_SITTER_CLI_VERSION" tree-sitter-cli

    if [[ ! -x "$pinned_binary" ]] || [[ "$("$pinned_binary" --version 2>/dev/null | awk '{ print $2 }')" != "$DOTFILES_TREE_SITTER_CLI_VERSION" ]]; then
        echo "tree-sitter-cli installation did not produce version $DOTFILES_TREE_SITTER_CLI_VERSION at $pinned_binary." >&2
        return 1
    fi
}

ensure_utf8_locale_linux() {
    if ! dotfiles_is_linux; then
        return
    fi

    if skip_ci_smoke "locale setup"; then
        return
    fi

    export LANG="en_US.UTF-8"
    export LC_ALL="en_US.UTF-8"

    if ! command -v locale-gen >/dev/null 2>&1 || ! command -v update-locale >/dev/null 2>&1; then
        echo "Skipping locale setup: locale-gen/update-locale not available."
        return
    fi

    echo "Ensuring UTF-8 locale (en_US.UTF-8)..."
    run_with_optional_sudo locale-gen en_US.UTF-8
    run_with_optional_sudo update-locale LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
}

install_oh_my_zsh() {
    local omz_dir="$HOME/.oh-my-zsh"

    if [[ -d "$omz_dir" ]]; then
        echo "Oh My Zsh is already installed."
        return
    fi

    echo "Installing Oh My Zsh..."
    run_cmd git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$omz_dir"
}

install_omz_plugin() {
    local plugin_name="$1"
    local repo_url="$2"
    local plugin_dir="$HOME/.oh-my-zsh/custom/plugins/$plugin_name"

    if [[ -d "$plugin_dir" ]]; then
        echo "Oh My Zsh plugin '$plugin_name' is already installed."
        return
    fi

    echo "Installing Oh My Zsh plugin '$plugin_name'..."
    run_cmd git clone --depth=1 "$repo_url" "$plugin_dir"
}

install_zsh_extras() {
    if skip_ci_smoke "Oh My Zsh extras install"; then
        return
    fi

    run_deferred_error_step "Oh My Zsh install" install_oh_my_zsh
    run_deferred_error_step "zsh-autosuggestions install" \
        install_omz_plugin "zsh-autosuggestions" "https://github.com/zsh-users/zsh-autosuggestions"
    run_deferred_error_step "zsh-syntax-highlighting install" \
        install_omz_plugin "zsh-syntax-highlighting" "https://github.com/zsh-users/zsh-syntax-highlighting.git"
    run_deferred_error_step "fzf-tab install" \
        install_omz_plugin "fzf-tab" "https://github.com/Aloxaf/fzf-tab"
}

# GitHub macOS images point bin/openssl at opt/openssl@1.1, which itself
# points at the Cellar. brew unlink follows one hop, so it removes nothing
# and `brew reinstall node` still fails while linking openssl@3.
remove_openssl11_bin_symlink() {
    local prefix openssl_bin resolved cellar

    prefix="$(brew --prefix 2>/dev/null || true)"
    if [[ -z "$prefix" ]]; then
        return 0
    fi

    openssl_bin="$prefix/bin/openssl"
    if [[ ! -L "$openssl_bin" ]]; then
        return 0
    fi

    if ! command -v realpath >/dev/null 2>&1; then
        echo "Could not resolve $openssl_bin: realpath not found." >&2
        return 1
    fi

    resolved="$(realpath "$openssl_bin" 2>/dev/null || true)"
    # realpath rewrites /var to /private/var on macOS. Resolve the Cellar
    # root the same way or the prefix check never matches.
    cellar="$(realpath "$prefix/Cellar/openssl@1.1" 2>/dev/null || true)"
    if [[ -z "$resolved" || -z "$cellar" || "$resolved" != "$cellar/"* ]]; then
        return 0
    fi

    echo "Removing $openssl_bin so Homebrew can link openssl@3."
    rm -f -- "$openssl_bin" || true
    if [[ -L "$openssl_bin" || -e "$openssl_bin" ]]; then
        echo "Could not remove $openssl_bin; openssl@1.1 still blocks linking openssl@3." >&2
        return 1
    fi
}

repair_homebrew_node_linkage() {
    if is_ci_smoke_install; then
        return 0
    fi

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: brew list --formula merve node; npm -v; remove bin/openssl when it resolves into openssl@1.1; brew reinstall merve node if npm cannot start"
        return 0
    fi

    if ! command -v brew >/dev/null 2>&1; then
        return 0
    fi

    if ! brew list --formula merve >/dev/null 2>&1 && ! brew list --formula node >/dev/null 2>&1; then
        return 0
    fi

    if command -v npm >/dev/null 2>&1 && npm -v >/dev/null 2>&1; then
        return 0
    fi

    echo "npm is not runnable; reinstalling Homebrew merve and node for the current simdutf library."
    (
        unset HOMEBREW_NO_AUTO_UPDATE HOMEBREW_NO_INSTALL_UPGRADE
        remove_openssl11_bin_symlink
        brew reinstall merve node
    )
}

install_hunkdiff() {
    if skip_ci_smoke "hunkdiff install"; then
        return
    fi

    if command -v hunk >/dev/null 2>&1; then
        echo "hunkdiff is already installed."
        return
    fi

    if ! command -v npm >/dev/null 2>&1; then
        echo "Skipping hunkdiff install: npm not found."
        return
    fi

    echo "Installing hunkdiff for Git Hunk aliases..."
    npm_install_global hunkdiff
}

install_node_neovim_host() {
    if skip_ci_smoke "Node.js Neovim host install"; then
        return
    fi

    if ! command -v npm >/dev/null 2>&1; then
        echo "Skipping Node.js Neovim host install: npm not found."
        return
    fi

    echo "Installing Node.js Neovim host..."
    npm_install_global neovim
}

install_ruby_neovim_host() {
    local gem_bindir

    if skip_ci_smoke "Ruby Neovim host install"; then
        return
    fi

    if ! command -v ruby >/dev/null 2>&1 || ! command -v gem >/dev/null 2>&1; then
        echo "Skipping Ruby Neovim host install: ruby/gem not found."
        return
    fi

    echo "Installing Ruby Neovim host..."
    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: gem install --user-install neovim"
        echo "DRY RUN: symlink neovim-ruby-host into $HOME/.local/bin"
        return
    fi

    gem install --user-install neovim || return $?
    gem_bindir="$(ruby -r rubygems -e 'print Gem.bindir(Gem.user_dir)')"
    mkdir -p "$HOME/.local/bin"
    if [[ -x "$gem_bindir/neovim-ruby-host" ]]; then
        ln -snf "$gem_bindir/neovim-ruby-host" "$HOME/.local/bin/neovim-ruby-host"
    fi
}

install_dependencies() {
    if ! should_manage_dependencies; then
        echo "Skipping dependency installation (--skip-deps)."
        return
    fi

    ensure_homebrew

    if dotfiles_is_linux; then
        install_linux_dependencies
        install_latest_neovim_linux
        return
    fi

    if [[ ! -f "$dir/Brewfile" ]]; then
        echo "Missing Brewfile: $dir/Brewfile" >&2
        exit 1
    fi

    echo "Installing macOS dependencies from Brewfile..."
    run_brew_bundle_install "$dir/Brewfile"
}

ensure_default_shell_is_zsh() {
    local zsh_path="${ZSH_PATH:-}"

    if [[ -z "$DRY_RUN" && ! -t 0 ]]; then
        echo "Skipping default shell change: non-interactive session."
        return
    fi

    if [[ "${SHELL:-}" == *zsh ]]; then
        echo "Default shell already uses zsh."
        return
    fi

    if [[ -z "$zsh_path" ]]; then
        zsh_path="$(command -v zsh 2>/dev/null || true)"
    fi

    if [[ -z "$zsh_path" ]]; then
        echo "Skipping default shell change: zsh not found yet."
        return
    fi

    if [[ -f /etc/shells ]] && ! grep -qx "$zsh_path" /etc/shells; then
        echo "Skipping default shell change: $zsh_path not listed in /etc/shells."
        echo "Add it to /etc/shells, then run: chsh -s $zsh_path"
        return
    fi

    if ! command -v chsh >/dev/null 2>&1; then
        echo "Skipping default shell change: chsh not available."
        echo "Set it manually with: chsh -s $zsh_path"
        return
    fi

    echo "Setting default shell to zsh ($zsh_path)..."
    if ! run_cmd chsh -s "$zsh_path"; then
        echo "WARNING: Could not change the default shell."
        echo "Set it manually with: chsh -s $zsh_path"
    fi
}

install_tpm() {
    local tpm_dir="$HOME/.tmux/plugins/tpm"

    if skip_ci_smoke "Tmux Plugin Manager install"; then
        return
    fi

    if [[ -d "$tpm_dir" ]]; then
        echo "TPM is already installed."
        return
    fi

    echo "Installing Tmux Plugin Manager (TPM)..."
    run_cmd git clone --depth=1 https://github.com/tmux-plugins/tpm "$tpm_dir"
}

is_operator_home() {
    local user home
    user="$(id -un)"
    eval "home=~${user}"
    [[ "$HOME" == "$home" ]]
}

emacs_plus_prefix() {
    local formula="${DOTFILES_EMACS_PLUS_FORMULA:-emacs-plus@31}"

    if ! command -v brew >/dev/null 2>&1; then
        return 1
    fi

    brew --prefix "$formula" 2>/dev/null
}

install_spacemacs() {
    local emacs_d="$HOME/.emacs.d"

    if skip_ci_smoke "Spacemacs clone"; then
        return
    fi

    if [[ -d "$emacs_d/.git" ]]; then
        echo "Spacemacs is already installed."
        return
    fi

    if [[ -e "$emacs_d" ]]; then
        echo "Skipping Spacemacs clone: $emacs_d already exists."
        return
    fi

    echo "Installing Spacemacs..."
    run_cmd git clone --depth=1 --branch "$DOTFILES_SPACEMACS_BRANCH" \
        "$DOTFILES_SPACEMACS_REPO" "$emacs_d"
}

prefer_emacs_plus_on_path() {
    local formula="${DOTFILES_EMACS_PLUS_FORMULA:-emacs-plus@31}"
    local prefix

    if ! dotfiles_is_macos; then
        return
    fi

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: brew --prefix $formula"
        echo "DRY RUN: brew list --formula emacs && brew unlink emacs"
        echo "DRY RUN: brew link --overwrite $formula"
        return
    fi

    if ! is_operator_home; then
        echo "Skipping emacs-plus PATH link: not running against the operator home."
        return
    fi

    prefix="$(emacs_plus_prefix || true)"
    if [[ -z "$prefix" || ! -x "$prefix/bin/emacs" ]]; then
        echo "Skipping emacs-plus PATH link: $formula is not installed."
        return
    fi

    if command -v brew >/dev/null 2>&1 && brew list --formula emacs >/dev/null 2>&1; then
        echo "Unlinking Homebrew core emacs so emacs-plus owns PATH."
        run_cmd brew unlink emacs
    fi

    echo "Linking $formula onto PATH."
    run_cmd brew link --overwrite "$formula"
}

install_macos_emacs_app() {
    local prefix dest client_src client_dest formula="${DOTFILES_EMACS_PLUS_FORMULA:-emacs-plus@31}"

    if ! dotfiles_is_macos; then
        return
    fi

    if skip_ci_smoke "Emacs.app copy"; then
        return
    fi

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: brew --prefix $formula"
        echo "DRY RUN: cp -R <prefix>/Emacs.app /Applications/Emacs.app"
        echo "DRY RUN: cp -R <prefix>/Emacs Client.app /Applications/Emacs Client.app"
        return
    fi

    if ! is_operator_home; then
        echo "Skipping Emacs.app copy: not running against the operator home."
        return
    fi

    prefix="$(emacs_plus_prefix || true)"
    dest="/Applications/Emacs.app"
    client_src="$prefix/Emacs Client.app"
    client_dest="/Applications/Emacs Client.app"

    if [[ -z "$prefix" || ! -d "$prefix/Emacs.app" ]]; then
        echo "Skipping Emacs.app copy: $formula is not installed."
        echo "Install it with: brew tap d12frosted/emacs-plus && brew install $formula"
        return
    fi

    if [[ -L "$dest" ]]; then
        echo "Replacing Emacs.app symlink in /Applications with a real app bundle."
        run_cmd rm -f "$dest"
    fi

    if [[ -d "$dest" && ! -L "$dest" ]]; then
        echo "Emacs.app is already installed in /Applications."
    else
        echo "Copying Emacs.app into /Applications (symlinks are ignored by Spotlight)."
        run_cmd cp -R "$prefix/Emacs.app" "$dest"
    fi

    if [[ ! -d "$client_src" ]]; then
        return
    fi

    if [[ -L "$client_dest" ]]; then
        run_cmd rm -f "$client_dest"
    fi

    if [[ -d "$client_dest" && ! -L "$client_dest" ]]; then
        echo "Emacs Client.app is already installed in /Applications."
    else
        echo "Copying Emacs Client.app into /Applications."
        run_cmd cp -R "$client_src" "$client_dest"
    fi
}

install_ghostty_terminfo() {
    local src name dest

    if ! dotfiles_is_macos; then
        return
    fi

    src="${DOTFILES_GHOSTTY_TERMINFO_DIR:-/Applications/Ghostty.app/Contents/Resources/terminfo}"
    if [[ ! -d "$src" ]]; then
        echo "Skipping Ghostty terminfo: Ghostty.app is not installed."
        return
    fi

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: cp Ghostty terminfo into $HOME/.terminfo"
        return
    fi

    # Emacs looks up TERM itself. Ghostty only ships xterm-ghostty inside
    # the app bundle, so a daemon started outside Ghostty cannot see it.
    for name in 78/xterm-ghostty 67/ghostty; do
        dest="$HOME/.terminfo/$name"
        mkdir -p "$(dirname "$dest")"
        cp -f "$src/$name" "$dest"
    done
    echo "Installed Ghostty terminfo for Emacs."
}

add_link_spec() {
    link_specs+=("$1|$2|$3")
}

platform_source_file() {
    local macos_source="$1"
    local linux_source="$2"

    if dotfiles_is_macos; then
        printf '%s\n' "$macos_source"
        return
    fi

    if dotfiles_is_linux; then
        printf '%s\n' "$linux_source"
        return
    fi

    printf '%s\n' "$macos_source"
}

platform_variant() {
    if dotfiles_is_macos; then
        printf '%s\n' "macos"
        return
    fi

    if dotfiles_is_linux; then
        printf '%s\n' "ubuntu"
        return
    fi

    printf '%s\n' "macos"
}

build_link_specs() {
    local ghostty_source platform_dir
    ghostty_source="$(platform_source_file "ghostty/config.macos" "ghostty/config.linux")"
    platform_dir="platforms/$(platform_variant)"

    link_specs=(
        "$platform_dir/.zshrc|$HOME/.zshrc|.zshrc in home directory"
        ".tmux.conf|$HOME/.tmux.conf|.tmux.conf in home directory"
        "tmux/common.conf|$HOME/.tmux/common.conf|tmux common config"
        "tmux/macos.conf|$HOME/.tmux/macos.conf|tmux macOS config"
        "tmux/linux.conf|$HOME/.tmux/linux.conf|tmux Linux config"
        "$platform_dir/.bash_profile|$HOME/.bash_profile|.bash_profile in home directory"
        ".fzf.zsh|$HOME/.fzf.zsh|.fzf.zsh in home directory"
        ".gitconfig|$HOME/.gitconfig|.gitconfig in home directory"
        "nvim|$HOME/.config/nvim|nvim in ~/.config directory"
        "$platform_dir/starship.toml|$HOME/.config/starship.toml|starship.toml in ~/.config directory"
        "emacs/.spacemacs|$HOME/.spacemacs|.spacemacs in home directory"
        "emacs/local.el|$HOME/.spacemacs.d/local.el|Spacemacs local config"
        "emacs/darwin.el|$HOME/.spacemacs.d/darwin.el|Spacemacs macOS config"
        "emacs/windows.el|$HOME/.spacemacs.d/windows.el|Spacemacs Windows config"
    )

    local ghostty_target
    if ghostty_target="$(dotfiles_ghostty_config_target 2>/dev/null)"; then
        add_link_spec "$ghostty_source" "$ghostty_target" "Ghostty config"
    fi

    if dotfiles_is_macos; then
        add_link_spec "rex/init.lua" "$HOME/.config/rex/init.lua" "Rex config"
    fi
}

validate_link_sources() {
    local spec relative_source target_link label source_file
    local failures=0

    for spec in "${link_specs[@]}"; do
        IFS='|' read -r relative_source target_link label <<< "$spec"
        source_file="$dir/$relative_source"
        if [[ ! -e "$source_file" && ! -L "$source_file" ]]; then
            echo "Missing link source: $source_file" >&2
            failures=1
        fi
    done

    if [[ ! -f "$dir/RectangleProConfig.json" ]]; then
        echo "Missing link source: $dir/RectangleProConfig.json" >&2
        failures=1
    fi

    return "$failures"
}

ensure_symlink() {
    local relative_source="$1"
    local target_link="$2"
    local label="$3"
    local source_file="$dir/$relative_source"
    local target_dir

    target_dir="$(dirname "$target_link")"
    run_cmd mkdir -p "$target_dir"

    if [[ -e "$target_link" && ! -L "$target_link" ]]; then
        echo "Backing up existing $label to $olddir"
        run_cmd mv "$target_link" "$olddir/"
    fi

    if [[ -L "$target_link" && "$target_link" -ef "$source_file" ]]; then
        echo "Symlink for $label is already correctly set up."
    else
        echo "Creating symlink for $label."
        run_cmd ln -snf "$source_file" "$target_link"
    fi
}

install_rectangle_pro_config() {
    local source_file="$dir/RectangleProConfig.json"
    local target_dir="$HOME/Library/Application Support/Rectangle Pro"
    local target_file="$target_dir/RectangleProConfig.json"

    if ! dotfiles_is_macos; then
        return 0
    fi

    if [[ ! -f "$source_file" ]]; then
        echo "Missing link source: $source_file" >&2
        return 1
    fi

    if [[ -f "$target_file" ]] && cmp -s "$source_file" "$target_file"; then
        echo "Rectangle Pro config is already staged for import."
        return 0
    fi

    if [[ -e "$target_file" && ! -L "$target_file" ]]; then
        echo "Backing up existing Rectangle Pro config to $olddir"
        run_cmd mv "$target_file" "$olddir/"
    fi

    echo "Staging Rectangle Pro config for import on its next launch."
    run_cmd mkdir -p "$target_dir"
    run_cmd cp "$source_file" "$target_file"
}

remove_obsolete_gitignore_global() {
    local target_link="$HOME/.gitignore_global"
    local expected="$dir/.gitignore_global"

    if [[ -L "$target_link" && "$target_link" -ef "$expected" ]]; then
        echo "Removing obsolete $target_link"
        run_cmd rm "$target_link"
        return
    fi

    if [[ -L "$target_link" ]]; then
        local current
        current="$(readlink "$target_link" 2>/dev/null || true)"
        if [[ "$current" == "$expected" || "$current" == *"/.gitignore_global" ]]; then
            echo "Removing obsolete $target_link"
            run_cmd rm "$target_link"
        fi
    fi
}

install_links() {
    local spec relative_source target_link label
    for spec in "${link_specs[@]}"; do
        IFS='|' read -r relative_source target_link label <<< "$spec"
        ensure_symlink "$relative_source" "$target_link" "$label"
    done

    remove_obsolete_gitignore_global
    install_rectangle_pro_config
}

install_pynvim_provider() {
    local debugpy_pip="$HOME/.local/share/nvim/mason/packages/debugpy/venv/bin/pip"

    if [[ ! -x "$debugpy_pip" ]]; then
        echo "Note: debugpy venv not found yet. Open Neovim and let Mason install debugpy,"
        echo "then re-run this script to set up the Python provider."
        return
    fi

    echo "Installing/updating pynvim in debugpy venv for Neovim Python provider..."
    run_cmd "$debugpy_pip" install --upgrade pynvim
}

run_nvim_bootstrap_step() {
    local label="$1"
    shift

    if should_force_nvim_bootstrap; then
        run_deferred_error_step "$label" env DOTFILES_CI_LOCK_READONLY=1 nvim --headless "$@"
    else
        run_deferred_error_step "$label" nvim --headless "$@"
    fi
}

bootstrap_neovim_environment() {
    local treesitter_languages lua_list treesitter_lua devdocs_entries devdocs_args
    treesitter_languages=("${DOTFILES_NVIM_TREESITTER_LANGUAGES[@]}")
    devdocs_entries=("${DOTFILES_DEVDOCS_ENTRIES[@]}")

    if [[ -n "$DRY_RUN" ]]; then
        echo "DRY RUN: bootstrap Neovim plugins, Mason tools, and treesitter parsers"
        return
    fi

    if ! command -v nvim >/dev/null 2>&1; then
        echo "Skipping Neovim bootstrap: nvim not found."
        return
    fi

    if ! [[ -t 0 ]] && ! should_force_nvim_bootstrap; then
        echo "Skipping Neovim bootstrap: non-interactive session."
        return
    fi

    if ! [[ -t 0 ]]; then
        echo "Forcing Neovim bootstrap in non-interactive session."
    fi

    echo "Bootstrapping Neovim plugins..."
    run_nvim_bootstrap_step "Neovim plugin restore" \
        "+Lazy! restore" \
        "+lua local config = require('lazy.core.config'); local plugin = require('lazy.core.plugin'); for _, spec in pairs(config.spec.plugins) do if plugin.has_errors(spec) then vim.cmd('cquit 1') end end" \
        +qa

    echo "Bootstrapping Mason tooling..."
    run_nvim_bootstrap_step "Mason tooling bootstrap" "+MasonUpdate" "+MasonToolsInstallSync" +qa

    lua_list="$(printf '"%s",' "${treesitter_languages[@]}")"
    lua_list="${lua_list%,}"
    treesitter_lua="local languages = {${lua_list}}; local ok, err = pcall(function() local treesitter = require('nvim-treesitter'); treesitter.install(languages):wait(300000); treesitter.update(languages):wait(300000); local missing = {}; for _, language in ipairs(languages) do if #vim.api.nvim_get_runtime_file('parser/' .. language .. '.so', true) == 0 then table.insert(missing, language) end end; if #missing > 0 then error('missing Treesitter parsers: ' .. table.concat(missing, ', ')) end end); if not ok then vim.api.nvim_err_writeln(err); vim.cmd('cquit 1') end"

    echo "Bootstrapping treesitter parsers..."
    run_nvim_bootstrap_step "Treesitter parser bootstrap" "+lua ${treesitter_lua}" +qa

    devdocs_args="$(printf '%s ' "${devdocs_entries[@]}")"
    devdocs_args="${devdocs_args% }"

    echo "Bootstrapping DevDocs offline docs..."
    run_nvim_bootstrap_step "DevDocs bootstrap" "+DevdocsFetch" "+DevdocsInstall ${devdocs_args}" +qa
}

main() {
    local install_status=0

    parse_args "$@"
    validate_platform
    build_link_specs
    validate_link_sources
    confirm_proceed
    prepare_backup_dir
    install_links
    install_dependencies
    export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
    echo "Checking optional platform tools..."
    warn_if_lldb_missing
    ensure_default_shell_is_zsh
    run_deferred_error_step "Starship install" install_starship
    run_deferred_error_step "Rustup install" install_rustup
    run_deferred_error_step "tree-sitter-cli install" install_tree_sitter_cli
    ensure_utf8_locale_linux
    install_zsh_extras
    run_deferred_error_step "Homebrew node linkage repair" repair_homebrew_node_linkage
    run_deferred_error_step "hunkdiff install" install_hunkdiff
    run_deferred_error_step "Node.js Neovim host install" install_node_neovim_host
    run_deferred_error_step "Ruby Neovim host install" install_ruby_neovim_host
    run_deferred_error_step "Tmux Plugin Manager install" install_tpm
    run_deferred_error_step "Spacemacs install" install_spacemacs
    run_deferred_error_step "emacs-plus PATH link" prefer_emacs_plus_on_path
    run_deferred_error_step "Emacs.app copy" install_macos_emacs_app
    run_deferred_error_step "Ghostty terminfo" install_ghostty_terminfo
    run_deferred_error_step "Python Neovim provider install" install_pynvim_provider
    bootstrap_neovim_environment

    if ! print_install_error_summary; then
        install_status=1
    fi
    cleanup_install_error_logs

    if [[ "$install_status" -ne 0 ]]; then
        echo "Dotfiles installation completed with errors."
        echo "Your original files are safe in $olddir"
        return "$install_status"
    fi

    echo "Dotfiles installation complete!"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
