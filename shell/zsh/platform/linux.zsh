(( $+aliases[update] )) && unalias update

function update {
  if ! command -v apt-get >/dev/null 2>&1; then
    echo "Ubuntu-focused setup: apt-get not found."
    return 1
  fi

  sudo apt-get update && sudo apt-get upgrade -y || return $?
  dotfiles_update_conda || return $?
  echo "Updates complete."
}
