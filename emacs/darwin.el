;; -*- lexical-binding: t; -*-
;; macOS Spacemacs settings. Windows loads emacs/windows.el instead.
;; auto-dark uses NS AppleScript on a GUI frame. A Rex tty frame has no
;; window-system, so allow the osascript fallback. Do not set
;; auto-dark-detection-method to winreg.
;;
;; emacs-plus still binds `ns-system-appearance-change-functions' in a
;; daemon or tty session. auto-dark prefers that hook, which never fires
;; without a GUI NS frame, so poll with osascript and re-check when a
;; client frame appears (`e` / emacsclient). The check is asynchronous:
;; `osascript` takes about 200ms and must not run before the frame is shown.

;; package-quickstart does not fill package-alist. Loading descriptors
;; before package-user-dir is set misses org and transient, so Spacemacs
;; installs and byte-compiles them on every startup.
(defun dotfiles/ensure-org-package-descriptors ()
  (when (and package-user-dir
             (file-directory-p package-user-dir)
             (not (assq 'org package-alist)))
    (require 'package)
    (package-load-all-descriptors)))
(add-hook 'configuration-layer-pre-load-hook
          #'dotfiles/ensure-org-package-descriptors)

;; Machine-local private settings (e.g. Org agenda/capture paths).
(let ((private (expand-file-name "~/.spacemacs.d/private.el")))
  (when (file-readable-p private)
    (load private nil t)))

;; Before the first Dired buffer. dired-quick-sort checks this once then.
(when-let* ((gls (or (executable-find "/opt/homebrew/bin/gls")
                     (executable-find "gls"))))
  (setq insert-directory-program gls))

(defvar dotfiles/auto-dark-process nil)
(defvar dotfiles/auto-dark-timer nil)

(defun dotfiles/apply-auto-dark (appearance)
  "Switch to APPEARANCE when it differs from the theme already showing."
  (when (and (memq appearance '(dark light))
             (featurep 'auto-dark)
             (bound-and-true-p auto-dark-mode)
             (fboundp 'auto-dark--set-theme)
             (not (and (eq appearance auto-dark--last-dark-mode-state)
                       (equal custom-enabled-themes
                              (auto-dark--themes-for-mode appearance)))))
    (auto-dark--set-theme appearance)))

(defun dotfiles/auto-dark-sentinel (process _event)
  "Apply the appearance printed by PROCESS."
  (when (memq (process-status process) '(exit signal))
    (unwind-protect
        (when (and (eq (process-exit-status process) 0)
                   (buffer-live-p (process-buffer process)))
          (let ((output (with-current-buffer (process-buffer process)
                          (buffer-string))))
            (cond
             ((string-match-p "\\<true\\>" output)
              (dotfiles/apply-auto-dark 'dark))
             ((string-match-p "\\<false\\>" output)
              (dotfiles/apply-auto-dark 'light)))))
      (when (eq process dotfiles/auto-dark-process)
        (setq dotfiles/auto-dark-process nil))
      (when-let* ((buffer (process-buffer process)))
        (when (buffer-live-p buffer)
          (kill-buffer buffer))))))

(defun dotfiles/sync-auto-dark (&optional _frame)
  "Re-read the macOS appearance without blocking the frame."
  (when (and (featurep 'auto-dark)
             (bound-and-true-p auto-dark-mode)
             (not (process-live-p dotfiles/auto-dark-process)))
    (setq dotfiles/auto-dark-process
          (make-process
           :name "dotfiles-auto-dark"
           :buffer (generate-new-buffer " *dotfiles-auto-dark*")
           :command '("osascript" "-e" "tell application \"System Events\" to tell appearance preferences to return dark mode")
           :noquery t
           :connection-type 'pipe
           :sentinel #'dotfiles/auto-dark-sentinel))))

(defun dotfiles/enable-auto-dark ()
  "Follow the macOS appearance. Must run after Spacemacs loads its theme."
  (require 'auto-dark nil t)
  (when (featurep 'auto-dark)
    (setq auto-dark-themes '((spacemacs-dark) (spacemacs-light))
          auto-dark-allow-osascript t
          auto-dark-detection-method 'osascript
          auto-dark-polling-interval-seconds 5)
    (auto-dark-mode 1)
    ;; Mode registers the NS appearance hook when that variable is bound,
    ;; and skips its own timer. That timer would call osascript synchronously.
    (when (fboundp 'auto-dark-stop-timer)
      (auto-dark-stop-timer))
    (when (timerp dotfiles/auto-dark-timer)
      (cancel-timer dotfiles/auto-dark-timer))
    (setq dotfiles/auto-dark-timer
          (run-with-timer 5 5 #'dotfiles/sync-auto-dark))
    (add-hook 'server-after-make-frame-hook #'dotfiles/sync-auto-dark)
    (add-hook 'after-make-frame-functions #'dotfiles/sync-auto-dark)))

;; user-init runs before `spacemacs/setup-startup-hook', which prepends its
;; own function. Appending here keeps this one after the delayed theme load.
;; `spacemacs/defer-until-after-user-config' is too early: that hook runs
;; before Spacemacs applies `spacemacs--delayed-user-theme'.
(add-hook 'emacs-startup-hook #'dotfiles/enable-auto-dark t)

(defun dotfiles/tty-transparent-background (frame &optional no-cache-clear force)
  "Let the terminal background show through on TTY FRAME.
Spacemacs paints `default' and the line-number column. A terminal
frame has no alpha channel, so clear those colors and leave Ghostty
or Rex visible. The current line, mode line, and region keep their
own colors."
  (when (or force
            (not (equal (face-background 'default frame) "unspecified-bg")))
    (dolist (face '(default
                     line-number
                     line-number-current-line
                     font-lock-comment-face
                     font-lock-warning-face))
      (when (facep face)
        (set-face-background face "unspecified-bg" frame)))
    ;; A realized face keeps its old background and then draws with the
    ;; default foreground. Drop that cache or the theme colors disappear.
    (unless no-cache-clear
      (clear-face-cache)
      (redraw-frame frame))
    t))

(defun dotfiles/gui-transparent-background (frame)
  "Clear the background of graphic FRAME.
Emacs Client.app opens this Cocoa frame with `emacsclient -c'.
`alpha-background' makes that background transparent and leaves
text opaque. The line-number column and fringe use the same
background. The current line, mode line, and region keep their
own colors."
  (set-frame-parameter frame 'alpha-background 0)
  (dolist (face '(line-number line-number-current-line fringe))
    (when (facep face)
      (set-face-attribute face frame :background 'unspecified))))

(defun dotfiles/transparent-background (&optional frame)
  "Show through the background of FRAME.
Terminal frames use the terminal color. Graphic frames clear
their own background."
  (let ((frame (or frame (selected-frame))))
    (when (frame-live-p frame)
      (if (display-graphic-p frame)
          (dotfiles/gui-transparent-background frame)
        (dotfiles/tty-transparent-background frame)))))

(defun dotfiles/transparent-background-all ()
  "Apply background transparency to every existing frame.
Theme changes repaint `default', including auto-dark."
  (let (tty-frames)
    (dolist (frame (frame-list))
      (when (frame-live-p frame)
        (if (display-graphic-p frame)
            (dotfiles/gui-transparent-background frame)
          (when (dotfiles/tty-transparent-background frame t t)
            (push frame tty-frames)))))
    (when tty-frames
      (clear-face-cache)
      (dolist (frame tty-frames)
        (redraw-frame frame)))))

;; user-init loads this file before the delayed theme, so the theme hook
;; catches the first load. Later frames are `e` or Emacs Client.app.
(add-hook 'spacemacs-post-theme-change-hook
          #'dotfiles/transparent-background-all 90)
(add-hook 'after-make-frame-functions
          #'dotfiles/transparent-background 90)
(add-hook 'server-after-make-frame-hook
          #'dotfiles/transparent-background 90)

;; Rex stores an OSC 52 copy for its own clients and does not put that
;; text on the macOS pasteboard. A drag in this Emacs is not a Rex
;; selection either: xterm-mouse-mode owns the pointer, so Rex's
;; copy-on-select never sees it. pbcopy is what other apps paste.
(defvar dotfiles/last-pbcopy nil
  "Last text this Emacs sent to the macOS pasteboard.")

(defun dotfiles/pbcopy (text)
  "Copy TEXT to the macOS pasteboard asynchronously."
  (when (and (stringp text)
             (not (string-empty-p text))
             (executable-find "pbcopy"))
    (setq dotfiles/last-pbcopy text)
    (let ((process-connection-type nil)
          (coding-system-for-write 'utf-8-unix))
      (let ((proc (make-process :name "dotfiles-pbcopy"
                                :buffer nil
                                :command '("pbcopy")
                                :connection-type 'pipe
                                :noquery t)))
        (process-send-string proc text)
        (process-send-eof proc)))
    text))

(defun dotfiles/pbpaste ()
  "Return the macOS pasteboard when another app copied it.
Nil when it is empty or still the text Emacs just copied, so yank
uses the kill ring."
  (when (executable-find "pbpaste")
    (with-temp-buffer
      (let ((coding-system-for-read 'utf-8-unix))
        (when (eq 0 (call-process "pbpaste" nil t nil))
          (let ((text (buffer-string)))
            (unless (or (string-empty-p text)
                        (equal text dotfiles/last-pbcopy))
              text)))))))

(defun dotfiles/interprogram-cut (text)
  "Copy TEXT with the macOS pasteboard on a terminal frame."
  (if (display-graphic-p)
      (gui-select-text text)
    (dotfiles/pbcopy text)))

(defun dotfiles/interprogram-paste ()
  "Paste the macOS pasteboard on a terminal frame."
  (if (display-graphic-p)
      (gui-selection-value)
    (dotfiles/pbpaste)))

(defun dotfiles/enable-terminal-clipboard ()
  "Use the macOS pasteboard for terminal Emacs copy and paste.
A mouse drag copies because `mouse-drag-copy-region' is `non-empty'."
  (setq interprogram-cut-function #'dotfiles/interprogram-cut
        interprogram-paste-function #'dotfiles/interprogram-paste
        mouse-drag-copy-region 'non-empty))

(add-hook 'emacs-startup-hook #'dotfiles/enable-terminal-clipboard)
(when after-init-time
  (dotfiles/enable-terminal-clipboard))

;; `restart-emacs' refuses to restart a daemon with tty frames and would
;; spawn an unmanaged `emacs --daemon' outside launchd. On macOS daemons,
;; save layouts for `SPC q r', write a sentinel so `e' reattaches in the
;; same terminal pane, and kickstart the LaunchAgent after exit.
(defvar spacemacs-force-resume-layouts nil)

(defun dotfiles/restart-flag-file ()
  "Path to the sentinel file telling `e' to restart and reattach."
  (expand-file-name
   "dotfiles/emacs-restart"
   (or (getenv "XDG_CACHE_HOME") "~/.cache")))

(defun dotfiles/resume-layouts-flag-file ()
  "Path to the sentinel file telling the next boot to resume layouts."
  (expand-file-name
   "dotfiles-resume-layouts"
   (if (boundp 'spacemacs-cache-directory)
       spacemacs-cache-directory
     "~/.emacs.d/.cache")))

(defun dotfiles/consume-resume-layouts-flag ()
  "Enable layout resume for this startup when requested by `SPC q r'."
  (let ((flag (dotfiles/resume-layouts-flag-file)))
    (when (file-exists-p flag)
      (delete-file flag)
      (setq spacemacs-force-resume-layouts t))))

(dotfiles/consume-resume-layouts-flag)

(defun dotfiles/restart-emacs-daemon (orig &optional args)
  "Restart the macOS `emacs-plus' daemon cleanly when running as a daemon."
  (if (not (daemonp))
      (funcall orig args)
    (let* ((resume (member "--resume-layouts" args))
           (restart-flag (dotfiles/restart-flag-file))
           (resume-flag (dotfiles/resume-layouts-flag-file))
           (uid (number-to-string (user-uid)))
           (formula (or (getenv "DOTFILES_EMACS_PLUS_FORMULA") "emacs-plus@31"))
           (write-flags
            (lambda ()
              (when (and resume (fboundp 'persp-save-state-to-file))
                (ignore-errors (persp-save-state-to-file)))
              (when resume
                (make-directory (file-name-directory resume-flag) t)
                (write-region "" nil resume-flag nil 'silent))
              (make-directory (file-name-directory restart-flag) t)
              (write-region "" nil restart-flag nil 'silent)))
           (kickstart-after-stop
            (lambda ()
              (when (executable-find "launchctl")
                (ignore-errors
                  (call-process
                   "/bin/sh" nil 0 nil "-c"
                   (format "sleep 0.05; launchctl kickstart gui/%s/sh.brew.%s >/dev/null 2>&1 || launchctl kickstart gui/%s/homebrew.mxcl.%s >/dev/null 2>&1"
                           uid formula uid formula))))))
           (kill-emacs-hook
            (append (cons write-flags kill-emacs-hook)
                    (list kickstart-after-stop))))
      (save-buffers-kill-emacs))))

(advice-add 'spacemacs/restart-emacs :around #'dotfiles/restart-emacs-daemon)
