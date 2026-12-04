;;; init.el --- vscode-flavoured emacs for agentic dev  -*- lexical-binding: t; -*-

(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(setq use-package-always-ensure t
      custom-file (locate-user-emacs-file "custom.el"))
(load custom-file 'noerror)

;;; editor basics

(use-package emacs
  :ensure nil
  :custom
  (inhibit-startup-screen t)
  (ring-bell-function #'ignore)
  (make-backup-files nil)
  (create-lockfiles nil)
  (use-short-answers t)
  (indent-tabs-mode nil)
  (global-auto-revert-non-file-buffers t)
  ;; scroll without waiting on syntax highlighting or right-to-left text checks
  (fast-but-imprecise-scrolling t)
  (redisplay-skip-fontification-on-input t)
  (scroll-conservatively 101)
  (auto-window-vscroll nil)
  (bidi-inhibit-bpa t)
  (bidi-paragraph-direction 'left-to-right)
  :hook (prog-mode . display-line-numbers-mode)
  :config
  ;; agents rewrite files on disk; buffers must follow without asking
  (global-auto-revert-mode)
  (cua-mode)
  (context-menu-mode)
  (pixel-scroll-precision-mode)
  (electric-pair-mode)
  (savehist-mode)
  (recentf-mode)
  (which-key-mode))

(use-package doom-themes :config (load-theme 'doom-one t))
(use-package nerd-icons)
(use-package doom-modeline :config (doom-modeline-mode))

;;; completion, search, project overview

(use-package dired-subtree)
(defun dired-click-expand (event)
  "Click a dir to fold its content open in place, a file to open it."
  (interactive "e")
  (mouse-set-point event)
  (when-let* ((file (dired-get-filename nil t)))
    (if (file-directory-p file) (dired-subtree-toggle) (dired-find-file))))
(use-package dired
  :ensure nil
  :custom (dired-kill-when-opening-new-dired-buffer t)
  ;; default click opens in the other window (a new split)
  :bind (:map dired-mode-map ([mouse-2] . dired-click-expand) ("TAB" . dired-subtree-toggle)))

(use-package vertico :config (vertico-mode))
(use-package orderless :custom (completion-styles '(orderless basic)))
(use-package marginalia :config (marginalia-mode))
(use-package consult)
(use-package corfu
  :custom (corfu-auto t)
  :config (global-corfu-mode))

(use-package treemacs
  :custom
  (treemacs-width 32)
  (treemacs-position 'right)
  ;; single click folds dirs open and opens files, like vscode
  :bind (:map treemacs-mode-map ([mouse-1] . treemacs-single-click-expand-action))
  :config
  (treemacs-follow-mode)
  (treemacs-project-follow-mode)
  (treemacs-filewatch-mode)
  (treemacs-git-mode 'deferred))
(use-package treemacs-nerd-icons :config (treemacs-load-theme "nerd-icons"))

;;; languages

(use-package treesit-auto
  :custom (treesit-auto-install 'prompt)
  :config
  (treesit-auto-add-to-auto-mode-alist 'all)
  (global-treesit-auto-mode))

(use-package eglot
  :ensure nil
  :hook ((go-ts-mode python-ts-mode typescript-ts-mode tsx-ts-mode js-ts-mode
          c-ts-mode c++-ts-mode rust-ts-mode) . eglot-ensure))

;;; git

(use-package magit
  :custom (magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1))
(use-package diff-hl
  :hook ((magit-pre-refresh . diff-hl-magit-pre-refresh)
         (magit-post-refresh . diff-hl-magit-post-refresh))
  :config
  (global-diff-hl-mode)
  (diff-hl-flydiff-mode)
  (diff-hl-show-hunk-mouse-mode)) ; click a fringe mark to see/revert the hunk

;;; agents

(use-package eat :custom (eat-kill-buffer-on-exit t))
(add-to-list 'load-path (locate-user-emacs-file "lisp"))
(require 'agents)
(require 'sidebar)

;; vscode-style workspace when launched inside a project: claude left, tree right
(add-hook 'emacs-startup-hook
          (lambda ()
            (when (project-current)
              (let ((editor (selected-window)))
                (treemacs-add-and-display-current-project-exclusively)
                (agent-claude)
                (select-window editor)))))

;;; vscode muscle memory

(keymap-global-set "C-p" #'project-find-file)
(keymap-global-set "C-S-p" #'execute-extended-command)
(keymap-global-set "C-S-f" #'consult-ripgrep)
(keymap-global-set "C-S-o" #'consult-imenu)
(keymap-global-set "C-b" #'treemacs)
(keymap-global-set "C-S-g" #'sidebar-git)
(keymap-global-set "C-S-e" #'sidebar-files)
(keymap-global-set "C-t" #'eglot-format-buffer)
(keymap-global-set "C-`" #'eat-project)
(keymap-global-set "C-c a" agent-map)
