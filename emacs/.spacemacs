;; -*- mode: emacs-lisp; lexical-binding: t -*-
;; This file is loaded by Spacemacs at startup.
;; It must be stored in your home directory.

(defun dotspacemacs/layers ()
  "Layer configuration:
This function should only modify configuration layer settings."
  (setq-default
   ;; Base distribution to use. This is a layer contained in the directory
   ;; `+distribution'. For now available distributions are `spacemacs-base'
   ;; or `spacemacs'. (default 'spacemacs)
   dotspacemacs-distribution 'spacemacs

   ;; Lazy installation of layers (i.e. layers are installed only when a file
   ;; with a supported type is opened). Possible values are `all', `unused'
   ;; and `nil'. `unused' will lazy install only unused layers (i.e. layers
   ;; not listed in variable `dotspacemacs-configuration-layers'), `all' will
   ;; lazy install any layer that support lazy installation even the layers
   ;; listed in `dotspacemacs-configuration-layers'. `nil' disable the lazy
   ;; installation feature and you have to explicitly list a layer in the
   ;; variable `dotspacemacs-configuration-layers' to install it.
   ;; (default 'unused)
   dotspacemacs-enable-lazy-installation 'unused

   ;; If non-nil then Spacemacs will ask for confirmation before installing
   ;; a layer lazily. (default t)
   ;; Language layers load on the first matching file without a prompt.
   dotspacemacs-ask-for-lazy-installation nil

   ;; List of additional paths where to look for configuration layers.
   ;; Paths must have a trailing slash (i.e. "~/.mycontribs/")
   dotspacemacs-configuration-layer-path '()

   ;; List of configuration layers to load.
   dotspacemacs-configuration-layers
   '(;; ruby, octave, html, emacs-lisp, c-c++, lua, and python are not
     ;; listed here. user-init loads each one on the first matching file
     ;; and does not write it back into this file.
     auto-completion
     better-defaults
     helm
     markdown
     multiple-cursors
     org
     (shell :variables
            shell-default-shell 'ghostel
            shell-default-position 'bottom)
     spell-checking
     syntax-checking
     ;; Disabled so its theme packages are not configured at startup.
     ;; Uncomment and restart when you want the mega-pack again.
     ;; themes-megapack
     version-control
     git
     treemacs)


   ;; List of additional packages that will be installed without being wrapped
   ;; in a layer (generally the packages are installed only and should still be
   ;; loaded using load/require/use-package in the user-config section below in
   ;; this file). If you need some configuration for these packages, then
   ;; consider creating a layer. You can also put the configuration in
   ;; `dotspacemacs/user-config'. To use a local version of a package, use the
   ;; `:location' property: '(your-package :location "~/path/to/your-package/")
   ;; Also include the dependencies as they will not be resolved automatically.
   dotspacemacs-additional-packages '(auto-dark diredfl highlight-indent-guides)

   ;; A list of packages that cannot be updated.
   dotspacemacs-frozen-packages '()

   ;; A list of packages that will not be installed and loaded.
   dotspacemacs-excluded-packages
   '(code-review
     dap-mode
     disaster
     eat
     emr
     esh-help
     eshell-prompt-extras
     eshell-z
     evil-escape
     forge
     ggtags
     git-messenger
     helm-cscope
     highlight-indentation
     indent-guide
     lsp-docker
     lsp-origami
     lsp-sourcekit
     multi-term
     multi-vterm
     org-present
     orgit
     orgit-forge
     smeargle
     swift-mode
     vterm
     xcscope)

   ;; Defines the behaviour of Spacemacs when installing packages.
   ;; Possible values are `used-only', `used-but-keep-unused' and `all'.
   ;; `used-only' installs only explicitly used packages and deletes any unused
   ;; packages as well as their unused dependencies. `used-but-keep-unused'
   ;; installs only the used packages but won't delete unused ones. `all'
   ;; installs *all* packages supported by Spacemacs and never uninstalls them.
   ;; (default is `used-only')
   ;; Language layers are absent from the startup list. Keep their packages
   ;; so the next boot does not uninstall them before the first file opens.
   dotspacemacs-install-packages 'used-but-keep-unused)
  ;; `configuration-layer/load' calls this function again and would drop a
  ;; language layer enabled for this process only. Put those specs back.
  (when (boundp 'dotfiles/session-language-layers)
    (dolist (spec (reverse dotfiles/session-language-layers))
      (add-to-list 'dotspacemacs-configuration-layers spec))))

(defun dotspacemacs/init ()
  "Initialization:
This function is called at the very beginning of Spacemacs startup,
before layer configuration.
It should only modify the values of Spacemacs settings."
  ;; This setq-default sexp is an exhaustive list of all the supported
  ;; spacemacs settings.
  (setq-default
   ;; Maximum allowed time in seconds to contact an ELPA repository.
   ;; (default 5)
   dotspacemacs-elpa-timeout 5

   ;; Set `gc-cons-threshold' and `gc-cons-percentage' when startup finishes.
   ;; This is an advanced option and should not be changed unless you suspect
   ;; performance issues due to garbage collection operations.
   ;; (default '(100000000 0.1))
   dotspacemacs-gc-cons '(100000000 0.1)

   ;; Set `read-process-output-max' when startup finishes.
   ;; This defines how much data is read from a foreign process.
   ;; Setting this >= 1 MB should increase performance for lsp servers
   ;; in emacs 27.
   ;; (default (* 1024 1024))
   dotspacemacs-read-process-output-max (* 1024 1024)

   ;; If non-nil then Spacelpa repository is the primary source to install
   ;; a locked version of packages. If nil then Spacemacs will install the
   ;; latest version of packages from MELPA. Spacelpa is currently in
   ;; experimental state please use only for testing purposes.
   ;; (default nil)
   dotspacemacs-use-spacelpa nil

   ;; If non-nil then verify the signature for downloaded Spacelpa archives.
   ;; (default t)
   dotspacemacs-verify-spacelpa-archives t

   ;; If non-nil then spacemacs will check for updates at startup
   ;; when the current branch is not `develop'. Note that checking for
   ;; new versions works via git commands, thus it calls GitHub services
   ;; whenever you start Emacs. (default nil)
   dotspacemacs-check-for-update nil

   ;; If non-nil, a form that evaluates to a package directory. For example, to
   ;; use different package directories for different Emacs versions, set this
   ;; to `emacs-version'. (default 'emacs-version)
   dotspacemacs-elpa-subdirectory 'emacs-version

   ;; One of `vim', `emacs' or `hybrid'.
   ;; `hybrid' is like `vim' except that `insert state' is replaced by the
   ;; `hybrid state' with `emacs' key bindings. The value can also be a list
   ;; with `:variables' keyword (similar to layers). Check the editing styles
   ;; section of the documentation for details on available variables.
   ;; (default 'vim)
   dotspacemacs-editing-style 'hybrid

   ;; If non-nil show the version string in the Spacemacs buffer. It will
   ;; appear as (spacemacs version)@(emacs version)
   ;; (default t)
   dotspacemacs-startup-buffer-show-version t

   ;; Specify the startup banner. Default value is `official', it displays
   ;; the official spacemacs logo. An integer value is the index of text
   ;; banner, `random' chooses a random text banner in `core/banners'
   ;; directory. A string value must be a path to an image format supported
   ;; by your Emacs build.
   ;; If the value is nil then no banner is displayed. (default 'official)
   dotspacemacs-startup-banner 'official

   ;; Scale factor controls the scaling (size) of the startup banner. Default
   ;; value is `auto' for scaling the logo automatically to fit all buffer
   ;; contents, to a maximum of the full image height and a minimum of 3 line
   ;; heights. If set to a number (int or float) it is used as a constant
   ;; scaling factor for the default logo size.
   dotspacemacs-startup-banner-scale 'auto

   ;; List of items to show in startup buffer or an association list of
   ;; the form `(list-type . list-size)`. If nil then it is disabled.
   ;; Possible values for list-type are:
   ;; `recents' `recents-by-project' `bookmarks' `projects' `agenda' `todos'.
   ;; List sizes may be nil, in which case
   ;; `spacemacs-buffer-startup-lists-length' takes effect.
   ;; The exceptional case is `recents-by-project', where list-type must be a
   ;; pair of numbers, e.g. `(recents-by-project . (7 .  5))', where the first
   ;; number is the project limit and the second the limit on the recent files
   ;; within a project.
   dotspacemacs-startup-lists '((recents . 5)
                                (projects . 7))

   ;; True if the home buffer should respond to rsize events. (default t)
   dotspacemacs-startup-buffer-responsive t

   ;; Show numbers before the startup list lines. (default t)
   dotspacemacs-show-startup-list-numbers t

   ;; The maximum delay in seconds between number key presses. (default 0.4)
   dotspacemacs-startup-buffer-multi-digit-delay 0.4

   ;; If non-nil, show file icons for entries and headings on Spacemacs home buffer.
   ;; This has no effect in terminal or if "nerd-icons" package or the font
   ;; is not installed. (default nil)
   dotspacemacs-startup-buffer-show-icons nil

   ;; Default major mode for a new empty buffer. Possible values are mode
   ;; names such as `text-mode'; and `nil' to use Fundamental mode.
   ;; (default `text-mode')
   dotspacemacs-new-empty-buffer-major-mode 'text-mode

   ;; Default major mode of the scratch buffer (default `text-mode')
   ;; Keep `fundamental-mode' so `spell-checking' does not spawn `aspell' at daemon boot.
   dotspacemacs-scratch-mode 'fundamental-mode

   ;; If non-nil, *scratch* buffer will be persistent. Things you write down in
   ;; *scratch* buffer will be saved and restored automatically.
   dotspacemacs-scratch-buffer-persistent nil

   ;; If non-nil, `kill-buffer' on *scratch* buffer
   ;; will bury it instead of killing.
   dotspacemacs-scratch-buffer-unkillable nil

   ;; Initial message in the scratch buffer, such as "Welcome to Spacemacs!"
   ;; (default nil)
   dotspacemacs-initial-scratch-message nil

   ;; List of themes, the first of the list is loaded when spacemacs starts.
   ;; Press `SPC T n' to cycle to the next theme in the list (works great
   ;; with 2 themes variants, one dark and one light). A theme from external
   ;; package can be defined with `:package', or a theme can be defined with
   ;; `:location' to download the theme package, refer the themes section in
   ;; DOCUMENTATION.org for the full theme specifications.
   dotspacemacs-themes '(spacemacs-dark
                         spacemacs-light)

   ;; Set the theme for the Spaceline. Supported themes are `spacemacs',
   ;; `all-the-icons', `custom', `doom', `vim-powerline' and `vanilla'. The
   ;; first three are spaceline themes. `doom' is the doom-emacs mode-line.
   ;; `vanilla' is default Emacs mode-line. `custom' is a user defined themes,
   ;; refer to the DOCUMENTATION.org for more info on how to create your own
   ;; spaceline theme. Value can be a symbol or list with additional properties.
   ;; (default '(spacemacs :separator wave :separator-scale 1.5))
   dotspacemacs-mode-line-theme '(spacemacs :separator wave :separator-scale 1.5)

   ;; If non-nil the cursor color matches the state color in GUI Emacs.
   ;; (default t)
   dotspacemacs-colorize-cursor-according-to-state t

   ;; Default font or prioritized list of fonts. This setting has no effect when
   ;; running Emacs in terminal. The font set here will be used for `default' and
   ;; `fixed-pitch' faces. The `:size' can be specified as
   ;; a non-negative integer (pixel size), or a floating-point (point size).
   ;; Point size is recommended, because it's device independent. (default 10.0)
   ;; Windows overrides the size in emacs/windows.el.
   dotspacemacs-default-font '("Source Code Pro"
                               :size 14.0
                               :weight normal
                               :width normal)

   ;; Default icons font, it can be `all-the-icons' or `nerd-icons'.
   dotspacemacs-default-icons-font 'all-the-icons

   ;; The leader key (default "SPC")
   dotspacemacs-leader-key "SPC"

   ;; The key used for Emacs commands `M-x' (after pressing on the leader key).
   ;; (default "SPC")
   dotspacemacs-emacs-command-key "SPC"

   ;; The key used for Vim Ex commands (default ":")
   dotspacemacs-ex-command-key ":"

   ;; The leader key accessible in `emacs state' and `insert state'
   ;; (default "M-m")
   dotspacemacs-emacs-leader-key "M-m"

   ;; Major mode leader key is a shortcut key which is the equivalent of
   ;; pressing `<leader> m`. Set it to `nil` to disable it. (default ",")
   dotspacemacs-major-mode-leader-key ","

   ;; Major mode leader key accessible in `emacs state' and `insert state'.
   ;; (default "C-M-m" for terminal mode, "M-<return>" for GUI mode).
   ;; Thus M-RET should work as leader key in both GUI and terminal modes.
   ;; C-M-m also should work in terminal mode, but not in GUI mode.
   dotspacemacs-major-mode-emacs-leader-key (if window-system "M-<return>" "C-M-m")

   ;; These variables control whether separate commands are bound in the GUI to
   ;; the key pairs `C-i', `TAB' and `C-m', `RET'.
   ;; Setting it to a non-nil value, allows for separate commands under `C-i'
   ;; and TAB or `C-m' and `RET'.
   ;; In the terminal, these pairs are generally indistinguishable, so this only
   ;; works in the GUI. (default nil)
   dotspacemacs-distinguish-gui-tab nil

   ;; Name of the default layout (default "Default")
   dotspacemacs-default-layout-name "Default"

   ;; If non-nil the default layout name is displayed in the mode-line.
   ;; (default nil)
   dotspacemacs-display-default-layout nil

   ;; If non-nil then the last auto saved layouts are resumed automatically upon
   ;; start. (default nil)
   dotspacemacs-auto-resume-layouts nil

   ;; If non-nil, auto-generate layout name when creating new layouts. Only has
   ;; effect when using the "jump to layout by number" commands. (default nil)
   dotspacemacs-auto-generate-layout-names nil

   ;; Size (in MB) above which spacemacs will prompt to open the large file
   ;; literally to avoid performance issues. Opening a file literally means that
   ;; no major mode or minor modes are active. (default is 1)
   dotspacemacs-large-file-size 1

   ;; Location where to auto-save files. Possible values are `original' to
   ;; auto-save the file in-place, `cache' to auto-save the file to another
   ;; file stored in the cache directory and `nil' to disable auto-saving.
   ;; (default 'cache)
   dotspacemacs-auto-save-file-location 'cache

   ;; Maximum number of rollback slots to keep in the cache. (default 5)
   dotspacemacs-max-rollback-slots 5

   ;; If non-nil, the paste transient-state is enabled. While enabled, after you
   ;; paste something, pressing `C-j' and `C-k' several times cycles through the
   ;; elements in the `kill-ring'. (default nil)
   dotspacemacs-enable-paste-transient-state nil

   ;; Which-key delay in seconds. The which-key buffer is the popup listing
   ;; the commands bound to the current keystroke sequence. (default 0.4)
   dotspacemacs-which-key-delay 0.4

   ;; Which-key frame position. Possible values are `right', `bottom' and
   ;; `right-then-bottom'. right-then-bottom tries to display the frame to the
   ;; right; if there is insufficient space it displays it at the bottom.
   ;; It is also possible to use a posframe with the following cons cell
   ;; `(posframe . position)' where position can be one of `center',
   ;; `top-center', `bottom-center', `top-left-corner', `top-right-corner',
   ;; `top-right-corner', `bottom-left-corner' or `bottom-right-corner'
   ;; (default 'bottom)
   dotspacemacs-which-key-position 'bottom

   ;; Control where `switch-to-buffer' displays the buffer. If nil,
   ;; `switch-to-buffer' displays the buffer in the current window even if
   ;; another same-purpose window is available. If non-nil, `switch-to-buffer'
   ;; displays the buffer in a same-purpose window even if the buffer can be
   ;; displayed in the current window. (default nil)
   dotspacemacs-switch-to-buffer-prefers-purpose nil

   ;; Make consecutive tab key presses after commands such as
   ;; `spacemacs/alternate-buffer' (SPC TAB) cycle through previous
   ;; buffers/windows/etc. Please see the option's docstring for more information.
   ;; Set the option to t in order to enable cycling for all current and
   ;; future cycling commands. Alternatively, choose a subset of the currently
   ;; supported commands: '(alternate-buffer alternate-window). (default nil)
   dotspacemacs-enable-cycling nil

   ;; Whether side windows (such as those created by treemacs or neotree)
   ;; are kept or minimized by `spacemacs/toggle-maximize-window' (SPC w m).
   ;; (default t)
   dotspacemacs-maximize-window-keep-side-windows t

   ;; If nil, no load-hints enabled. If t, enable the `load-hints' which will
   ;; put the most likely path on the top of `load-path' to reduce walking
   ;; through the whole `load-path'. It's an experimental feature to speedup
   ;; Spacemacs on Windows. Refer the FAQ.org "load-hints" session for details.
   dotspacemacs-enable-load-hints nil

   ;; If non-nil, enable the `package-quickstart' feature to avoid activating
   ;; all package autoloads one by one.
   ;; Requires building and maintaining a quickstart autoload file for all
   ;; installed packages.
   ;; Refer to the FAQ.org "package-quickstart" section for details.
   ;; (default nil)
   dotspacemacs-enable-package-quickstart t

   ;; If non-nil a progress bar is displayed when spacemacs is loading. This
   ;; may increase the boot time on some systems and emacs builds, set it to
   ;; nil to boost the loading time. (default t)
   dotspacemacs-loading-progress-bar nil

   ;; If non-nil the frame is fullscreen when Emacs starts up. (default nil)
   ;; (Emacs 24.4+ only)
   dotspacemacs-fullscreen-at-startup nil

   ;; If non-nil `spacemacs/toggle-fullscreen' will not use native fullscreen.
   ;; Use to disable fullscreen animations in OSX. (default nil)
   dotspacemacs-fullscreen-use-non-native nil

   ;; If non-nil the frame is maximized when Emacs starts up.
   ;; Takes effect only if `dotspacemacs-fullscreen-at-startup' is nil.
   ;; (default t) (Emacs 24.4+ only)
   dotspacemacs-maximized-at-startup t

   ;; If non-nil the frame is undecorated when Emacs starts up. Combine this
   ;; variable with `dotspacemacs-maximized-at-startup' to obtain fullscreen
   ;; without external boxes. Also disables the internal border. (default nil)
   dotspacemacs-undecorated-at-startup nil

   ;; A value from the range (0..100), in increasing opacity, which describes
   ;; the transparency level of a frame when it's active or selected.
   ;; Transparency can be toggled through `toggle-transparency'. (default 90)
   dotspacemacs-active-transparency 90

   ;; A value from the range (0..100), in increasing opacity, which describes
   ;; the transparency level of a frame when it's inactive or deselected.
   ;; Transparency can be toggled through `toggle-transparency'. (default 90)
   dotspacemacs-inactive-transparency 90

   ;; A value from the range (0..100), in increasing opacity, which describes the
   ;; transparency level of a frame background when it's active or selected. Transparency
   ;; can be toggled through `toggle-background-transparency'. (default 90)
   dotspacemacs-background-transparency 90

   ;; If non-nil show the titles of transient states. (default t)
   dotspacemacs-show-transient-state-title t

   ;; If non-nil show the color guide hint for transient state keys. (default t)
   dotspacemacs-show-transient-state-color-guide t

   ;; If non-nil unicode symbols are displayed in the mode line.
   ;; If you use Emacs as a daemon and wants unicode characters only in GUI set
   ;; the value to quoted `display-graphic-p'. (default t)
   dotspacemacs-mode-line-unicode-symbols t

   ;; If non-nil smooth scrolling (native-scrolling) is enabled. Smooth
   ;; scrolling overrides the default behavior of Emacs which recenters point
   ;; when it reaches the top or bottom of the screen. (default t)
   dotspacemacs-smooth-scrolling t

   ;; Show the scroll bar while scrolling. The auto hide time can be configured
   ;; by setting this variable to a number. (default t)
   dotspacemacs-scroll-bar-while-scrolling t

   ;; Control line numbers activation.
   ;; If set to `t', `relative' or `visual' then line numbers are enabled in all
   ;; `prog-mode' and `text-mode' derivatives. If set to `relative', line
   ;; numbers are relative. If set to `visual', line numbers are also relative,
   ;; but only visual lines are counted. For example, folded lines will not be
   ;; counted and wrapped lines are counted as multiple lines.
   ;; This variable can also be set to a property list for finer control:
   ;; '(:relative nil
   ;;   :visual nil
   ;;   :disabled-for-modes dired-mode
   ;;                       doc-view-mode
   ;;                       markdown-mode
   ;;                       org-mode
   ;;                       pdf-view-mode
   ;;                       text-mode
   ;;   :size-limit-kb 1000)
   ;; When used in a plist, `visual' takes precedence over `relative'.
   ;; (default nil)
   dotspacemacs-line-numbers t

   ;; Code folding method. Possible values are `evil', `origami' and `vimish'.
   ;; (default 'evil)
   dotspacemacs-folding-method 'evil

   ;; If non-nil and `dotspacemacs-activate-smartparens-mode' is also non-nil,
   ;; `smartparens-strict-mode' will be enabled in programming modes.
   ;; (default nil)
   dotspacemacs-smartparens-strict-mode nil

   ;; If non-nil smartparens-mode will be enabled in programming modes.
   ;; (default t)
   dotspacemacs-activate-smartparens-mode t

   ;; If non-nil pressing the closing parenthesis `)' key in insert mode passes
   ;; over any automatically added closing parenthesis, bracket, quote, etc...
   ;; This can be temporary disabled by pressing `C-q' before `)'.
   ;; Only effective when `dotspacemacs-activate-smartparens-mode' is non-nil.
   ;; Redundant when `smartparens-strict-mode' is enabled. (default nil)
   dotspacemacs-smart-closing-parenthesis nil

   ;; Select a scope to highlight delimiters. Possible values are `any',
   ;; `current', `all' or `nil'. Default is `all' (highlight any scope and
   ;; emphasis the current one). (default 'all)
   dotspacemacs-highlight-delimiters 'all

   ;; If non-nil, start an Emacs server if one is not already running.
   ;; (default nil)
   dotspacemacs-enable-server nil

   ;; Set the emacs server socket location.
   ;; If nil, uses whatever the Emacs default is, otherwise a directory path
   ;; like \"~/.emacs.d/server\". It has no effect if
   ;; `dotspacemacs-enable-server' is nil.
   ;; (default nil)
   dotspacemacs-server-socket-dir nil

   ;; If non-nil, advise quit functions to keep server open when quitting.
   ;; (default nil)
   dotspacemacs-persistent-server nil

   ;; List of search tool executable names. Spacemacs uses the first installed
   ;; tool of the list. Supported tools are `rg', `ag', `ack' and `grep'.
   ;; (default '("rg" "ag" "ack" "grep"))
   dotspacemacs-search-tools '("rg" "ag" "ack" "grep")

   ;; The backend used for undo/redo functionality. Possible values are
   ;; `undo-redo', `undo-fu' and `undo-tree' see also `evil-undo-system'.
   ;; Note that saved undo history does not get transferred when changing
   ;; your undo system from or to undo-tree. (default `undo-redo')
   dotspacemacs-undo-system 'undo-redo

   ;; Format specification for setting the frame title.
   ;; %a - the `abbreviated-file-name', or `buffer-name'
   ;; %t - `projectile-project-name'
   ;; %I - `invocation-name'
   ;; %S - `system-name'
   ;; %U - contents of $USER
   ;; %b - buffer name
   ;; %f - visited file name
   ;; %F - frame name
   ;; %s - process status
   ;; %p - percent of buffer above top of window, or Top, Bot or All
   ;; %P - percent of buffer above bottom of window, perhaps plus Top, or Bot or All
   ;; %m - mode name
   ;; %n - Narrow if appropriate
   ;; %z - mnemonics of buffer, terminal, and keyboard coding systems
   ;; %Z - like %z, but including the end-of-line format
   ;; If nil then Spacemacs uses default `frame-title-format' to avoid
   ;; performance issues, instead of calculating the frame title by
   ;; `spacemacs/title-prepare' all the time.
   ;; (default "%I@%S")
   dotspacemacs-frame-title-format "%I@%S"

   ;; Format specification for setting the icon title format
   ;; (default nil - same as frame-title-format)
   dotspacemacs-icon-title-format nil

   ;; Color highlight trailing whitespace in all prog-mode and text-mode derived
   ;; modes such as c++-mode, python-mode, emacs-lisp, html-mode, rst-mode etc.
   ;; (default t)
   dotspacemacs-show-trailing-whitespace t

   ;; Delete whitespace while saving buffer. Possible values are `all'
   ;; to aggressively delete empty line and long sequences of whitespace,
   ;; `trailing' to delete only the whitespace at end of lines, `changed' to
   ;; delete only whitespace for changed lines or `nil' to disable cleanup.
   ;; The variable `global-spacemacs-whitespace-cleanup-modes' controls
   ;; which major modes have whitespace cleanup enabled or disabled
   ;; by default.
   ;; (default nil)
   dotspacemacs-whitespace-cleanup nil

   ;; If non-nil activate `clean-aindent-mode' which tries to correct
   ;; virtual indentation of simple modes. This can interfere with mode specific
   ;; indent handling like has been reported for `go-mode'.
   ;; If it does deactivate it here.
   ;; (default t)
   dotspacemacs-use-clean-aindent-mode t

   ;; Accept SPC as y for prompts if non-nil. (default nil)
   dotspacemacs-use-SPC-as-y nil

   ;; If non-nil shift your number row to match the entered keyboard layout
   ;; (only in insert state). Currently supported keyboard layouts are:
   ;; `qwerty-us', `qwertz-de' and `querty-ca-fr'.
   ;; New layouts can be added in `spacemacs-editing' layer.
   ;; (default nil)
   dotspacemacs-swap-number-row nil

   ;; Either nil or a number of seconds. If non-nil zone out after the specified
   ;; number of seconds. (default nil)
   dotspacemacs-zone-out-when-idle nil

   ;; Run `spacemacs/prettify-org-buffer' when
   ;; visiting README.org files of Spacemacs.
   ;; (default nil)
   dotspacemacs-pretty-docs nil

   ;; If nil the home buffer shows the full path of agenda items
   ;; and todos. If non-nil only the file name is shown.
   dotspacemacs-home-shorten-agenda-source nil

   ;; If non-nil then byte-compile some of Spacemacs files.
   dotspacemacs-byte-compile nil))

(defun dotspacemacs/user-env ()
  "Environment variables setup.
This function defines the environment variables for your Emacs session. By
default it calls `spacemacs/load-spacemacs-env' which loads the environment
variables declared in `~/.spacemacs.env' or `~/.spacemacs.d/.spacemacs.env'.
See the header of this file for more information."
  (spacemacs/load-spacemacs-env)
  )

(defun dotfiles/git-commit-body-fill-column ()
  "Wrap the commit body at the conventional column.
`git-commit' does not fill the summary line."
  (setq-local fill-column 72))

(defun dotfiles/load-git-commit-editor ()
  "Load Magit's commit editor before a daemon accepts clients.
`emacs --daemon' calls `server-start' after `after-init-hook' and before
`emacs-startup-hook'. Setup in `dotspacemacs/user-config' runs too late:
emacsclient has already opened COMMIT_EDITMSG in `fundamental-mode'."
  (when (require 'git-commit nil t)
    (add-hook 'git-commit-setup-hook #'dotfiles/git-commit-body-fill-column)
    (add-hook 'git-commit-setup-hook #'git-commit-setup-flyspell)
    (global-git-commit-mode 1)))

(defvar dotfiles/lazy-language-layers
  '((python :variables
            python-backend 'lsp
            python-lsp-server 'pyright
            python-test-runner 'pytest)
    ruby
    octave
    html
    emacs-lisp
    (c-c++ :variables
           c-c++-backend 'lsp-clangd)
    lua)
  "Language layers enabled on first use, not at startup.")

(defvar dotfiles/ensuring-language-layer nil)

(defvar dotfiles/session-language-layers nil
  "Language layer specs enabled for this Emacs process only.")

(defun dotfiles/lazy-language-layer-spec (layer-name)
  "Return the configured spec for LAYER-NAME."
  (or (cl-find-if (lambda (spec)
                    (eq (if (listp spec) (car spec) spec) layer-name))
                  dotfiles/lazy-language-layers)
      layer-name))

(defun dotfiles/add-layer-for-session (layer-name)
  "Enable LAYER-NAME until this Emacs process exits.
Spacemacs otherwise inserts the layer into this file.
`dotspacemacs/layers' rebuilds the layer list on every load, so the
spec is kept in `dotfiles/session-language-layers' and put back there."
  (unless (configuration-layer/layer-used-p layer-name)
    (let ((spec (dotfiles/lazy-language-layer-spec layer-name)))
      (cl-pushnew spec dotfiles/session-language-layers :test #'equal)
      (add-to-list 'dotspacemacs-configuration-layers spec))
    t))

(defun dotfiles/ensure-language-layer (layer-name)
  "Load LAYER-NAME once per Emacs process.
`auto-layer.el' does not cover `c-c++' or `emacs-lisp'.
Loading the layer switches to the Spacemacs buffer. Font Lock
then starts there, and the file that triggered the load stays
unhighlighted. Show that file again and run its major mode there.
A load that leaves the file in `fundamental-mode' runs the mode again."
  (when (and (not dotfiles/ensuring-language-layer)
             (not (configuration-layer/layer-used-p layer-name)))
    (let ((dotfiles/ensuring-language-layer t)
          (mode major-mode)
          (buffer (current-buffer))
          (window (selected-window))
          (frame (selected-frame)))
      (when (dotspacemacs/add-layer layer-name)
        (let (spacemacs-sync-packages)
          (configuration-layer/load))
        (when (frame-live-p frame)
          (select-frame frame))
        (when (buffer-live-p buffer)
          (cond
           ((window-live-p window)
            (set-window-buffer window buffer)
            (select-window window))
           (t
            (pop-to-buffer buffer)))
          (with-current-buffer buffer
            (when (memq major-mode (list mode 'fundamental-mode))
              (funcall mode))))))))

(defun dotspacemacs/user-init ()
  "Initialization for user code:
This function is called immediately after `dotspacemacs/init', before layer
configuration.
It is mostly for variables that should be set before packages are loaded.
If you are unsure, try setting them in `dotspacemacs/user-config' first."
  ;; `package-install' calls `package-initialize', then
  ;; `package-quickstart-refresh' calls it again. Emacs warns about
  ;; that second call during startup. The refresh only needs a fresh
  ;; package list, so reread the descriptors directly.
  (require 'cl-lib)
  ;; Keep compile and native-comp logs in background buffers so they do not
  ;; split the Spacemacs home buffer on startup or package updates.
  (defvar native-comp-async-report-warnings-errors)
  (setq native-comp-async-report-warnings-errors 'silent)
  (add-to-list 'display-buffer-alist
               '("\\`\\*\\(?:Compile-Log\\|Async-native-compile-log\\)\\*\\'"
                 (display-buffer-no-window)
                 (allow-no-window . t)))
  (defun dotfiles/reload-package-descriptors (&optional no-activate)
    "Reread installed packages without `package-initialize'."
    (setq package-alist nil)
    (package-load-all-descriptors)
    (package-read-all-archive-contents)
    (unless no-activate
      (package-activate-all))
    (package--build-compatibility-table))
  (define-advice package-quickstart-refresh
      (:around (orig &rest args) dotfiles-skip-second-initialize)
    "Skip a second `package-initialize' when packages are already loaded."
    (if package--initialized
        (cl-letf (((symbol-function 'package-initialize)
                   #'dotfiles/reload-package-descriptors))
          (apply orig args))
      (apply orig args)))
  (advice-add 'dotspacemacs/add-layer :override #'dotfiles/add-layer-for-session)
  (defun dotfiles/ensure-c-c++-layer ()
    (dotfiles/ensure-language-layer 'c-c++))
  (defun dotfiles/ensure-emacs-lisp-layer ()
    (dotfiles/ensure-language-layer 'emacs-lisp))
  (defun dotfiles/ensure-python-layer ()
    (dotfiles/ensure-language-layer 'python))
  (add-hook 'c-mode-hook #'dotfiles/ensure-c-c++-layer)
  (add-hook 'c++-mode-hook #'dotfiles/ensure-c-c++-layer)
  (add-hook 'emacs-lisp-mode-hook #'dotfiles/ensure-emacs-lisp-layer)
  (add-hook 'python-mode-hook #'dotfiles/ensure-python-layer)
  ;; emacs/local.el loads emacs/darwin.el or emacs/windows.el.
  ;; Windows font, quickstart, and frame settings must be set here, before
  ;; Spacemacs applies the default font and installs packages.
  (let ((local (expand-file-name "~/.spacemacs.d/local.el")))
    (when (file-readable-p local)
      (load local nil t)))
  ;; Rex's TERM is xterm-rex. Emacs has no term file by that name.
  (add-to-list 'term-file-aliases '("xterm-rex" . "xterm-256color"))
  (add-hook 'after-init-hook #'dotfiles/load-git-commit-editor))

(defun dotspacemacs/user-config ()
  "Configuration for user code:
This function is called at the very end of Spacemacs startup, after layer
configuration.
Put your configuration code here, except for variables that should be set
before packages are loaded."
  (with-eval-after-load 'dired
    ;; dired-quick-sort-setup takes S. Spacemacs already binds s to the
    ;; sort menu, so put S back on Dired's symlink command.
    (defun dotfiles/dired-restore-symlink-key (&rest _)
      (define-key dired-mode-map (kbd "S") #'dired-do-symlink)
      (evil-define-key 'normal dired-mode-map (kbd "S") #'dired-do-symlink)
      (evil-define-key 'motion dired-mode-map (kbd "S") #'dired-do-symlink))
    (advice-add 'dired-quick-sort-setup :after #'dotfiles/dired-restore-symlink-key)
    (define-key dired-mode-map (kbd "<mouse-2>") #'dired-mouse-find-file)
    ;; Permissions, sizes, dates, and suffixes use the theme's diredfl faces.
    (when (require 'diredfl nil t)
      (diredfl-global-mode 1)))
  ;; The home buffer runs a button on mouse-down and ignores mouse-up so a
  ;; press and a release do not both fire. Rex delivers the release only.
  (defun dotfiles/spacemacs-buffer-mouse-1 (event)
    "Open the home-buffer button under a mouse-up EVENT."
    (interactive "e")
    (unless (eq last-command 'spacemacs-buffer//mouse-1)
      (spacemacs-buffer//mouse-1 event)))
  (with-eval-after-load 'core-spacemacs-buffer
    (define-key spacemacs-buffer-mode-map [mouse-1]
                #'dotfiles/spacemacs-buffer-mouse-1)
    (with-eval-after-load 'evil
      (evil-make-overriding-map spacemacs-buffer-mode-map 'motion)))
  ;; Update Packages runs from that mouse click. read-answer treats a mouse
  ;; event as a request for a dialog, the dialog returns nil, and downcase
  ;; signals char-or-string-p before a prompt appears. Ask in the minibuffer.
  (defun dotfiles/update-packages-in-minibuffer (orig &rest args)
    (let ((use-dialog-box nil))
      (apply orig args)))
  (advice-add 'configuration-layer/update-packages :around
              #'dotfiles/update-packages-in-minibuffer)
  ;; A daemon draws the home buffer on its 80-column frame. emacsclient
  ;; then shows that buffer in a wider pane without a later size change,
  ;; so check again after the frame exists.
  (defvar dotfiles/spacemacs-home-refresh-scheduled nil)
  (defun dotfiles/spacemacs-home-window (&optional frame)
    (let ((buf (and (boundp 'spacemacs-buffer-name)
                    (get-buffer spacemacs-buffer-name))))
      (when buf
        (if (framep frame)
            (get-buffer-window buf frame)
          (get-buffer-window buf t)))))
  (defun dotfiles/refresh-spacemacs-home-now ()
    (setq dotfiles/spacemacs-home-refresh-scheduled nil)
    (let ((win (dotfiles/spacemacs-home-window)))
      (when (and win
                 (boundp 'spacemacs-buffer--window-width)
                 (fboundp 'spacemacs-buffer/goto-buffer)
                 (not (eq (window-width win) spacemacs-buffer--window-width)))
        (with-selected-window win
          (setq spacemacs-buffer--last-width nil)
          (spacemacs-buffer/goto-buffer t)))))
  (defun dotfiles/refresh-spacemacs-home-width (&optional frame)
    "Redraw the home buffer when FRAME is wider than the drawn banner."
    (let ((win (dotfiles/spacemacs-home-window frame)))
      (when (and win
                 (not dotfiles/spacemacs-home-refresh-scheduled)
                 (boundp 'spacemacs-buffer--window-width)
                 (not (eq (window-width win) spacemacs-buffer--window-width)))
        (setq dotfiles/spacemacs-home-refresh-scheduled t)
        (run-with-timer 0 nil #'dotfiles/refresh-spacemacs-home-now))))
  (defun dotfiles/schedule-spacemacs-home-center (&rest _)
    (dolist (delay '(0 0.2 1.0))
      (run-with-timer delay nil #'dotfiles/refresh-spacemacs-home-width)))
  (add-hook 'server-after-make-frame-hook #'dotfiles/schedule-spacemacs-home-center)
  (add-hook 'window-size-change-functions #'dotfiles/refresh-spacemacs-home-width)
  (add-hook 'emacs-startup-hook #'dotfiles/schedule-spacemacs-home-center)
  ;; eza --icons prints Nerd Font private-use glyphs. Source Code Pro has
  ;; none of them, so Emacs draws hex boxes. Keep the text font and only
  ;; fall back for those icon ranges.
  (when (fboundp 'set-fontset-font)
    (let ((icon-font "FiraCode Nerd Font Mono"))
      (dolist (range '((#xe000 . #xf8ff)
                       (#xf0000 . #xffffd)
                       (#x100000 . #x10fffd)))
        (set-fontset-font t range icon-font nil 'prepend))))
  ;; Scroll long lines horizontally instead of wrapping them.
  (setq-default truncate-lines t
                word-wrap nil)
  (defun dotfiles/disable-line-wrap ()
    (visual-line-mode -1)
    (setq truncate-lines t
          word-wrap nil))
  (add-hook 'after-change-major-mode-hook #'dotfiles/disable-line-wrap)
  ;; A faint guide at every indent level. The package's own color is
  ;; computed from the frame background, which transparency sets to
  ;; unspecified, so the bar was drawn in the text color.
  (defun dotfiles/theme-color (face attribute)
    "Return FACE ATTRIBUTE from the loaded theme, before transparency."
    (let* ((theme (car custom-enabled-themes))
           (spec (cadr (assq theme (get face 'theme-face))))
           (chosen (and spec (face-spec-choose spec)))
           (color (plist-get chosen attribute)))
      (when (and (stringp color)
                 (not (string-prefix-p "unspecified" color)))
        color)))

  (defun dotfiles/indent-guide-color ()
    "A neutral gray a short step from the theme background."
    (let* ((bg (dotfiles/theme-color 'default :background))
           (fg (dotfiles/theme-color 'default :foreground))
           (bg-rgb (and bg (color-name-to-rgb bg)))
           (fg-rgb (and fg (color-name-to-rgb fg))))
      (when (and bg-rgb fg-rgb)
        (let* ((lightness (nth 2 (apply #'color-rgb-to-hsl bg-rgb)))
               ;; A light theme needs a longer step or the bar disappears
               ;; into the paper. A dark theme only needs a short step.
               (amount (if (< lightness 0.5) 0.22 0.58))
               (mixed (cl-mapcar
                       (lambda (b f)
                         (+ (* (- 1.0 amount) b) (* amount f)))
                       bg-rgb fg-rgb))
               (gray (/ (apply #'+ mixed) 3.0))
               (keep 0.15)
               (neutral (cl-mapcar
                         (lambda (c)
                           (+ (* keep c) (* (- 1.0 keep) gray)))
                         mixed)))
          (apply #'color-rgb-to-hex (append neutral '(2)))))))

  (defun dotfiles/indent-guide-bitmap (width height crep zrep)
    "Draw a one-pixel guide centered in the character cell."
    (let* ((left (max 0 (/ (1- width) 2)))
           (right (max 0 (- width left 1)))
           (row (nconc (make-list left zrep)
                       (list crep)
                       (make-list right zrep))))
      (make-list (max 1 height) row)))

  (defun dotfiles/apply-indent-guides (&rest _)
    "Color indent guides from the current theme and redraw them."
    (when (featurep 'highlight-indent-guides)
      (setq highlight-indent-guides-auto-enabled nil)
      (when-let* ((color (dotfiles/indent-guide-color)))
        (set-face-attribute 'highlight-indent-guides-character-face nil
                            :foreground color
                            :background 'unspecified
                            :weight 'normal))
      (when (boundp 'highlight-indent-guides--bitmap-memo)
        (clrhash highlight-indent-guides--bitmap-memo))
      (dolist (buffer (buffer-list))
        (with-current-buffer buffer
          (when (bound-and-true-p highlight-indent-guides-mode)
            (font-lock-flush))))))

  (defun dotfiles/enable-indent-guides ()
    "Show a hairline at each indent level.
A GUI frame draws a one-pixel line. A terminal uses the same faint
color on a vertical bar."
    (setq-local highlight-indent-guides-method
                (if (display-graphic-p) 'bitmap 'character))
    (when (bound-and-true-p highlight-indent-guides-mode)
      (highlight-indent-guides-mode -1))
    (when (fboundp 'highlight-indent-guides-mode)
      (highlight-indent-guides-mode 1)))

  (defvar dotfiles/indent-guides-blank-running nil
    "Non-nil while blank-line guides are being filled in.")

  (defun dotfiles/indent-guide-line-prefix ()
    "Guide text for this line's indentation, or nil when it has none."
    (let ((pos (line-beginning-position))
          (end (save-excursion (back-to-indentation) (point)))
          pieces guided)
      (while (< pos end)
        (let ((prop (get-text-property pos 'highlight-indent-guides-prop)))
          (if (and prop (nth 2 prop))
              (progn
                (setq guided t)
                (push (propertize
                       (string highlight-indent-guides-character)
                       'face 'highlight-indent-guides-character-face)
                      pieces))
            (push " " pieces)))
        (setq pos (1+ pos)))
      (when guided
        (apply #'concat (nreverse pieces)))))

  (defun dotfiles/indent-guide-neighbor (direction)
    "Return (INDENT . PREFIX) for the next code line in DIRECTION."
    (save-excursion
      (let (found)
        (while (and (not found) (= (forward-line direction) 0))
          (unless (or (looking-at-p "[[:space:]]*$")
                      (let ((state (syntax-ppss)))
                        (or (nth 3 state) (nth 4 state))))
            (setq found t)))
        (when found
          (cons (current-indentation) (dotfiles/indent-guide-line-prefix))))))

  (defun dotfiles/indent-guide-trim (prefix indent)
    "Keep the guide columns in PREFIX that sit below INDENT."
    (when (and prefix (> indent 0))
      (let ((i 0)
            (len (length prefix))
            pieces guided)
        (while (and (< i len) (< i indent))
          (if (eq (aref prefix i) highlight-indent-guides-character)
              (progn
                (setq guided t)
                (push (propertize (string highlight-indent-guides-character)
                                  'face 'highlight-indent-guides-character-face)
                      pieces))
            (push " " pieces))
          (setq i (1+ i)))
        (when guided
          (apply #'concat (nreverse pieces))))))

  (defun dotfiles/indent-guide-following-prefix (&optional prev-code)
    "Guide text a blank line should show.
This is the next code line's guides. A dedent drops the deeper
guides, so the line stops at the end of a block."
    (let ((next (dotfiles/indent-guide-neighbor 1)))
      (when next
        (or (cdr next)
            (let ((prev (if (eq prev-code 'unset)
                            (dotfiles/indent-guide-neighbor -1)
                          prev-code)))
              (when prev
                (dotfiles/indent-guide-trim (cdr prev) (car next))))))))

  (defun dotfiles/indent-guides-clear-blanks (start end)
    "Remove blank-line indent guides from START to END."
    (dolist (ov (overlays-in start end))
      (when (overlay-get ov 'dotfiles-indent-guide)
        (delete-overlay ov))))

  (defun dotfiles/indent-guides-paint (prefix)
    "Show PREFIX on the current line without changing its text."
    (let ((bol (line-beginning-position))
          (eol (line-end-position)))
      (if (= bol eol)
          (let ((ov (make-overlay bol bol nil t nil))
                (str (copy-sequence prefix)))
            (put-text-property 0 1 'cursor t str)
            (overlay-put ov 'dotfiles-indent-guide t)
            (overlay-put ov 'before-string str))
        (dotimes (i (min (length prefix) (- eol bol)))
          (when (eq (aref prefix i) highlight-indent-guides-character)
            (let ((ov (make-overlay (+ bol i) (+ bol i 1) nil t nil)))
              (overlay-put ov 'dotfiles-indent-guide t)
              (overlay-put ov 'evaporate t)
              (overlay-put ov 'display
                           (propertize
                            (string highlight-indent-guides-character)
                            'face 'highlight-indent-guides-character-face))))))))

  (defun dotfiles/indent-guides-on-blank-lines (start end)
    "Keep indent guides running through blanks and string lines.
A blank line uses the next code line's guides. A line inside a
string or comment keeps the guides of the code around it, so a
multi-line quote does not punch a hole in the block."
    (unless dotfiles/indent-guides-blank-running
      (let ((dotfiles/indent-guides-blank-running t)
            (from (save-excursion
                    (goto-char start) (line-beginning-position)))
            (to (save-excursion
                  (goto-char end) (line-end-position)))
            (prev-code 'unset)
            (blank-prefix 'unset))
        (dotfiles/indent-guides-clear-blanks from to)
        (save-excursion
          (goto-char from)
          (while (and (not (eobp)) (< (point) to))
            (let* ((state (syntax-ppss))
                   (in-literal (or (nth 3 state) (nth 4 state))))
              (cond
               ((and (looking-at-p "[[:space:]]*$") (not in-literal))
                (when (eq blank-prefix 'unset)
                  (when (eq prev-code 'unset)
                    (setq prev-code (dotfiles/indent-guide-neighbor -1)))
                  (setq blank-prefix
                        (dotfiles/indent-guide-following-prefix prev-code)))
                (when blank-prefix
                  (dotfiles/indent-guides-paint blank-prefix)))
               (in-literal
                (setq blank-prefix 'unset)
                (when (eq prev-code 'unset)
                  (setq prev-code (dotfiles/indent-guide-neighbor -1)))
                (when-let* ((prefix (and prev-code
                                         (dotfiles/indent-guide-trim
                                          (cdr prev-code)
                                          (current-indentation)))))
                  (dotfiles/indent-guides-paint prefix)))
               (t
                (setq blank-prefix 'unset
                      prev-code (cons (current-indentation)
                                      (dotfiles/indent-guide-line-prefix))))))
            (forward-line 1))))))

  (with-eval-after-load 'highlight-indent-guides
    (setq highlight-indent-guides-method 'character
          highlight-indent-guides-character ?\u2502
          highlight-indent-guides-responsive nil
          highlight-indent-guides-auto-enabled nil
          highlight-indent-guides-delay 0
          highlight-indent-guides-bitmap-function
          #'dotfiles/indent-guide-bitmap)
    (advice-add 'highlight-indent-guides--guide-region :after
                #'dotfiles/indent-guides-on-blank-lines)
    (advice-add 'highlight-indent-guides--unguide-region :after
                #'dotfiles/indent-guides-clear-blanks)
    (dotfiles/apply-indent-guides))
  (add-hook 'prog-mode-hook #'dotfiles/enable-indent-guides)
  (add-hook 'spacemacs-post-theme-change-hook #'dotfiles/apply-indent-guides)
  (remove-hook 'prog-mode-hook #'highlight-indent-guides-mode)
  (remove-hook 'prog-mode-hook #'indent-guide-mode)
  ;; Trackpad side-scroll arrives as wheel-left/wheel-right. Pass
  ;; SET-MINIMUM so auto-hscroll does not snap back to point.
  (defun dotfiles/wheel-scroll-left (&optional n)
    (scroll-left n t))
  (defun dotfiles/wheel-scroll-right (&optional n)
    (scroll-right n t))
  (setq mouse-wheel-tilt-scroll t
        mwheel-scroll-left-function #'dotfiles/wheel-scroll-left
        mwheel-scroll-right-function #'dotfiles/wheel-scroll-right)
  ;; Spacemacs auto-layer claims .m for Octave and still prompts after the
  ;; layer is removed. https://github.com/syl20bnr/spacemacs/issues/5634
  (setq auto-mode-alist
        (seq-remove
         (lambda (entry)
           (and (member (car entry) '("\\.m\\'" "\\(\\.m\\'\\)"))
                (not (eq (cdr entry) 'objc-mode))))
         auto-mode-alist))
  (add-to-list 'auto-mode-alist '("\\.m\\'" . objc-mode))
  (defun dotfiles/prefer-python-mode ()
    "Let Emacs `python-mode' own .py files.
The Spacemacs lazy rule loads the layer in the home buffer and
leaves the file in `fundamental-mode'."
    (setq auto-mode-alist
          (seq-remove
           (lambda (entry)
             (equal (car entry) "\\(\\.py\\'\\)"))
           auto-mode-alist))
    (add-to-list 'auto-mode-alist '("\\.py\\'" . python-mode)))
  (dotfiles/prefer-python-mode)
  (add-hook 'configuration-layer-post-load-hook
            #'dotfiles/prefer-python-mode)
  (defun dotfiles/maybe-start-objc-lsp ()
    (when (fboundp 'lsp)
      (lsp)))
  (add-hook 'objc-mode-hook #'dotfiles/maybe-start-objc-lsp)
  ;; clangd adds an #include for whatever header defines a completed
  ;; symbol, even internal ones like <_time.h>.
  (setq lsp-clients-clangd-args
        '("--header-insertion=never" "--header-insertion-decorators=0"))
  ;; RET indents, then clangd's on-type format can put point back in
  ;; front of that indent. Those spaces are trailing whitespace, so they
  ;; draw red, and typing inserts before them.
  (defun dotfiles/point-after-line-indent ()
    "Move point to after this line's indentation when it is still inside it."
    (let ((limit (save-excursion (back-to-indentation) (point))))
      (when (< (point) limit)
        (goto-char limit))))
  (defun dotfiles/newline-leave-point-after-indent ()
    (when (eq last-command-event ?\n)
      (dotfiles/point-after-line-indent)))
  (defun dotfiles/lsp-newline-leave-point-after-indent (&rest _)
    (when (eq last-command 'newline)
      (dotfiles/point-after-line-indent)))
  (add-hook 'post-self-insert-hook
            #'dotfiles/newline-leave-point-after-indent 90)
  (add-hook 'lsp-after-apply-edits-hook
            #'dotfiles/lsp-newline-leave-point-after-indent)
  ;; "fd" leaves insert mode, which eats the letters in "fd" while typing.
  (with-eval-after-load 'evil-escape
    (evil-escape-mode -1))
  ;; A horizontal trackpad fling calls `scroll-left' with no upper bound.
  ;; Emacs will scroll thousands of columns past the end of every line.
  ;; The window is then only truncation markers, and the fling back has to
  ;; cover that whole distance. Stop at the longest line actually on screen.
  (defun dotfiles/window-hscroll-limit (window)
    "Return the furthest WINDOW should scroll horizontally.
Nil when the visible lines are not known yet. Zero when they fit."
    (let ((max-col 0)
          (seen nil))
      (with-current-buffer (window-buffer window)
        (save-excursion
          (goto-char (window-start window))
          (let ((end (window-end window))
                (lines (max 1 (window-body-height window))))
            (when (and end (< end (point)))
              (setq end nil))
            (while (and (not (eobp))
                        (> lines 0)
                        (or (not end) (< (point) end)))
              (setq seen t)
              (end-of-line)
              (setq max-col (max max-col (current-column)))
              (forward-line 1)
              (setq lines (1- lines))))))
      (when seen
        (max 0 (- max-col (window-max-chars-per-line window))))))
  (defun dotfiles/clamp-hscroll ()
    "Keep horizontal scroll inside the text on screen."
    (dolist (window (window-list nil 'no-minibuf))
      (when (and (window-live-p window)
                 (> (window-hscroll window) 0))
        (let ((limit (dotfiles/window-hscroll-limit window)))
          (when (and limit (> (window-hscroll window) limit))
            (with-selected-window window
              ;; An interactive scroll pins a minimum. Clear that pin,
              ;; or the next redisplay puts the window back out past the text.
              (set-window-hscroll window 0)
              (scroll-right 0 t)
              (unless (zerop limit)
                (set-window-hscroll window limit))))))))
  (add-hook 'post-command-hook #'dotfiles/clamp-hscroll 90)
  (defun dotfiles/unused-package-dir-p (name)
    "Non-nil when ELPA directory NAME is excluded or an unused megapack theme/game."
    (or (and (boundp 'dotspacemacs-excluded-packages)
             (cl-some
              (lambda (pkg)
                (string-match-p
                 (concat "\\`" (regexp-quote (symbol-name pkg)) "-[0-9]")
                 name))
              dotspacemacs-excluded-packages))
        (and (not (string-prefix-p "spacemacs-theme-" name))
             (string-match-p
              "\\`\\(?:2048-game\\|pacmacs\\|sudoku\\|typit\\|color-theme-sanityinc-\\(?:solarized\\|tomorrow\\)\\|zonokai-emacs\\|.*-themes?\\)-[0-9]"
              name))))
  (defun dotfiles/prune-unused-packages ()
    "Delete excluded and leftover `themes-megapack'/game dirs from `package-user-dir'."
    (interactive)
    (let ((removed 0))
      (when (and (boundp 'package-user-dir)
                 package-user-dir
                 (file-directory-p package-user-dir))
        (dolist (entry (directory-files package-user-dir nil "\\`[^.]"))
          (let ((full (expand-file-name entry package-user-dir)))
            (when (and (file-directory-p full)
                       (dotfiles/unused-package-dir-p entry))
              (delete-directory full t)
              (setq removed (1+ removed)))))
        (when (and (> removed 0) (fboundp 'package-quickstart-refresh))
          (package-quickstart-refresh)))
      (message "Pruned %d unused/excluded package(s)." removed)
      removed)))


;; Do not write anything past this comment. This is where Emacs will
;; auto-generate custom variable definitions.
(defun dotspacemacs/emacs-custom-settings ()
  "Emacs custom settings.
This is an auto-generated function, do not modify its content directly, use
Emacs customize menu instead.
This function is called at the very end of Spacemacs initialization."
  (custom-set-variables
   ;; custom-set-variables was added by Custom.
   ;; If you edit it by hand, you could mess it up, so be careful.
   ;; Your init file should contain only one such instance.
   ;; If there is more than one, they won't work right.
   '(package-selected-packages
     '(ace-link add-node-modules-path aggressive-indent all-the-icons
                anaconda-mode auto-compile auto-dark auto-highlight-symbol
                avy-jump-helm-line browse-at-remote bui bundler
                centered-cursor-mode chruby clean-aindent-mode code-cells
                column-enforce-mode company company-c-headers company-emoji
                company-web counsel counsel-css cpp-auto-include cython-mode
                define-word devdocs diff-hl diminish dired-quick-sort
                diredfl disable-mouse dotenv-mode drag-stuff dumb-jump
                edit-indirect elisp-def elisp-demos elisp-slime-nav emmet-mode
                emoji-cheat-sheet-plus enh-ruby-mode eval-sexp-fu evil-anzu
                evil-args evil-cleverparens evil-collection evil-easymotion
                evil-evilified-state evil-exchange evil-goggles
                evil-iedit-state evil-indent-plus evil-lion evil-lisp-state
                evil-matchit evil-mc evil-nerd-commenter evil-numbers evil-org
                evil-surround evil-textobj-line evil-tutor evil-unimpaired
                evil-visual-mark-mode evil-visualstar expand-region eyebrowse
                fancy-battery flycheck gendoxy gh-md gnuplot
                golden-ratio google-c-style google-translate haml-mode helm-ag
                helm-comint helm-css-scss helm-descbinds helm-make
                helm-mode-manager helm-org helm-org-rifle helm-projectile
                helm-purpose helm-pydoc helm-swoop helm-xref hide-comnt
                highlight-indent-guides
                highlight-numbers highlight-parentheses hl-todo holy-mode
                htmlize hungry-delete hybrid-mode impatient-mode
                inf-ruby info+ inspector ivy link-hint live-py-mode lorem-ipsum
                macrostep markdown-mode markdown-toc minitest mmt
                multi-line nameless open-junk-file org-cliplink org-contrib
                org-download org-mime org-pomodoro org-projectile
                org-rich-yank org-superstar overseer page-break-lines paradox
                password-generator pcre2el pip-requirements pipenv pippel
                poetry popwin prettier-js pug-mode py-isort pydoc pyenv-mode
                pylookup python-pytest quickrun rainbow-delimiters rake rbenv
                restart-emacs robe rspec-mode rubocop rubocopfmt
                ruby-hash-syntax ruby-refactor ruby-test-mode ruby-tools rvm
                sass-mode scss-mode simple-httpd slim-mode space-doc spaceline
                spacemacs-purpose-popwin spacemacs-whitespace-cleanup
                sphinx-doc string-edit-at-point string-inflection swiper
                symbol-overlay symon tagedit term-cursor toc-org treemacs-evil
                treemacs-icons-dired treemacs-persp treemacs-projectile
                undo-fu-session uuidgen valign vi-tilde-fringe vmd-mode
                volatile-highlights vundo web-beautify web-completion-data
                web-mode wgrep winum writeroom-mode ws-butler yaml yapfify
                yasnippet))
   '(warning-suppress-log-types
     '((spacemacs delete-current-file-key-bindings-change))))
  (custom-set-faces
   ;; custom-set-faces was added by Custom.
   ;; If you edit it by hand, you could mess it up, so be careful.
   ;; Your init file should contain only one such instance.
   ;; If there is more than one, they won't work right.
   )
  )
