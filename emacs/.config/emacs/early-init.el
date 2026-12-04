;;; early-init.el --- startup speed and chrome  -*- lexical-binding: t; -*-

;; big gc threshold during startup, normal again once loaded
(setq gc-cons-threshold most-positive-fixnum)
(add-hook 'emacs-startup-hook (lambda () (setq gc-cons-threshold (* 64 1024 1024))))

(setq read-process-output-max (* 4 1024 1024)) ; lsp + agent terminals stream a lot
(setq frame-inhibit-implied-resize t)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)
(push '(font . "FiraCode Nerd Font-11") default-frame-alist)

;; package compile noise popped up as extra panes; still readable in its buffers
(setq native-comp-async-report-warnings-errors 'silent)
(setq display-buffer-alist
      '(("\\*\\(Compile-Log\\|Warnings\\)\\*" (display-buffer-no-window) (allow-no-window . t))))
