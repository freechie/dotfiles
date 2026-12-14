#!/usr/bin/env bats

@test "all Emacs Lisp files byte-compile without errors" {
  if ! command -v emacs &> /dev/null; then
    skip "emacs is not installed"
  fi

  local elc_dir="$BATS_TEST_TMPDIR/elc"
  mkdir -p "$elc_dir"

  run env ELC_DIR="$elc_dir" emacs --batch -Q --eval '(progn
    (require (quote bytecomp))
    (let ((byte-compile-error-on-warn nil)
          (out-dir (getenv "ELC_DIR")))
      (dolist (f (list "emacs/local.el" "emacs/darwin.el" "emacs/windows.el" "emacs/windows-early-init.el" "emacs/.spacemacs"))
        (let ((dest (expand-file-name (concat (file-name-nondirectory f) "c") out-dir)))
          (let ((byte-compile-dest-file-function (lambda (_) dest)))
            (unless (byte-compile-file f)
              (kill-emacs 1)))))))'
  [ "$status" -eq 0 ]
}

@test "Emacs Lisp ERT unit tests pass" {
  if ! command -v emacs &> /dev/null; then
    skip "emacs is not installed"
  fi

  local home_dir="$BATS_TEST_TMPDIR/home"
  mkdir -p "$home_dir"

  run env HOME="$home_dir" emacs --batch -Q -l "$PWD/tests/emacs.el" -f ert-run-tests-batch-and-exit
  if [ "$status" -ne 0 ]; then
    echo "$output"
  fi
  [ "$status" -eq 0 ]
}
