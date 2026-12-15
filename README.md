# Dotfiles

[![Tests](https://github.com/freechie/dotfiles/actions/workflows/test.yml/badge.svg)](https://github.com/freechie/dotfiles/actions/workflows/test.yml)
[![Full bootstrap](https://github.com/freechie/dotfiles/actions/workflows/full-bootstrap.yml/badge.svg)](https://github.com/freechie/dotfiles/actions/workflows/full-bootstrap.yml)
[![macOS](https://img.shields.io/badge/macOS-supported-000000?logo=apple&logoColor=white)](https://support.apple.com/guide/mac-help/welcome/mac)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-supported-E95420?logo=ubuntu&logoColor=white)](https://documentation.ubuntu.com/)
[![Windows](https://img.shields.io/badge/Windows-supported-0078D4?logo=windows&logoColor=white)](https://learn.microsoft.com/windows/)

Terminal-focused dotfiles for macOS, Ubuntu/Linux, and Windows (PowerShell 7).
See the [command cheat sheet](https://freechie.github.io/dotfiles/) (`docs/`) for keybindings and daily commands.

## Install

**macOS & Ubuntu:**

```bash
git clone https://github.com/freechie/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh              # or --dry-run / --skip-deps
```

**Windows (PowerShell 7):**

```powershell
git clone https://github.com/freechie/dotfiles.git $HOME\dotfiles
cd $HOME\dotfiles
./install.ps1             # or -DryRun / -SkipDeps
```

Replaced files are backed up to `~/dotfiles_backup_<timestamp>` before symlinking.

## What's Included

- **Shell:** `.zshrc`, `.bash_profile`, shared helpers in `shell/`, PowerShell profile in `platforms/windows/`
- **Neovim:** `nvim/`, plugin pins in `nvim/lazy-lock.json`
- **Spacemacs:** `emacs/.spacemacs` + `emacs/local.el` (`darwin.el` / `windows.el`), `~/.emacs.d` cloned from `develop`
- **Terminals:** `ghostty/` configs and `rex/init.lua`
- **Prompt & Git:** `starship.toml` (`platforms/windows/starship.toml` on Windows), `.gitconfig`, repo `.gitignore`
- **macOS Apps:** `RectangleProConfig.json`, `Emacs.app` copied to `/Applications` when `emacs-plus@31` is installed
- **Toolchain:** `config/toolchain.sh` (package lists, minimum versions, pinned URLs, SHA256 checksums)

## Optional macOS Profiles

```bash
brew bundle --file=Brewfile.terminal-gui
brew bundle --file=Brewfile.vscode
brew bundle --file=Brewfile.heavy
```

Personal macOS profile (`dark-notify` + `emacs-plus@31`):

```bash
brew tap cormacrelf/tap
brew trust --formula cormacrelf/tap/dark-notify
brew tap d12frosted/emacs-plus
brew bundle --file=Brewfile.personal-macos
```

## Windows Notes

- `.gitconfig` stays unlinked (uses a macOS SSH signing key path).
- Neovim Treesitter builds need MinGW `CC` set to `x86_64-w64-mingw32-gcc.exe` and `tree-sitter.exe` on `PATH`.
- Fonts (elevated PowerShell): `choco install SourceCodePro nerd-fonts-FiraCode -y`.

## Verify & Update

```bash
./scripts/doctor.sh
./scripts/verify-nvim.sh
./test.sh
```

- `update`: platform-specific system update helper.
- `bbu`: writes an ignored `Brewfile.snapshot` for reviewing Homebrew changes.

## License

MIT
