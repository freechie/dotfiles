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
(add-hook 'configuration-layer-pre-load-hook
          (lambda ()
            (when (and package-user-dir
                       (file-directory-p package-user-dir)
                       (not (assq 'org package-alist)))
              (require 'package)
              (package-load-all-descriptors))))

(setq org-agenda-files
      '("/Users/what/Sites/intro-to-algorithms/study/STUDY.org"))
(setq org-capture-templates
      '(("p" "Post-mortem" entry
         (file+headline "/Users/what/Sites/intro-to-algorithms/study/log.org" "Post-mortems")
         (file "/Users/what/Sites/intro-to-algorithms/notes/org-templates/post-mortem.org"))
        ("o" "Outreach" entry
         (file "/Users/what/Sites/intro-to-algorithms/notes/companies.org")
         (file "/Users/what/Sites/intro-to-algorithms/notes/org-templates/outreach.org"))
        ("d" "6.006 day" entry
         (file+headline "/Users/what/Sites/intro-to-algorithms/study/log.org" "Progress")
         (file "/Users/what/Sites/intro-to-algorithms/study/org-templates/day.org"))))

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

(defun dotfiles/tty-transparent-background (frame)
  "Let the terminal background show through on TTY FRAME.
Spacemacs paints `default' and the line-number column. A terminal
frame has no alpha channel, so clear those colors and leave Ghostty
or Rex visible. The current line, mode line, and region keep their
own colors."
  (dolist (face '(default
                   line-number
                   line-number-current-line
                   font-lock-comment-face
                   font-lock-warning-face))
    (when (facep face)
      (set-face-background face "unspecified-bg" frame)))
  ;; A realized face keeps its old background and then draws with the
  ;; default foreground. Drop that cache or the theme colors disappear.
  (clear-face-cache)
  (redraw-frame frame))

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
  (dolist (frame (frame-list))
    (dotfiles/transparent-background frame)))

;; user-init loads this file before the delayed theme, so the theme hook
;; catches the first load. Later frames are `e` or Emacs Client.app.
(add-hook 'spacemacs-post-theme-change-hook
          #'dotfiles/transparent-background-all 90)
(add-hook 'after-make-frame-functions
          #'dotfiles/transparent-background 90)
(add-hook 'server-after-make-frame-hook
          #'dotfiles/transparent-background 90)
