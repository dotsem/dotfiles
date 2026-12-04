;;; sidebar.el --- clickable Files / Git / History tabs on the right sidebar  -*- lexical-binding: t; -*-

(require 'treemacs)
(require 'magit)

(defun sidebar--root ()
  (if-let* ((p (project-current))) (project-root p) default-directory))

(defun sidebar--close (buf)
  (when-let* ((win (and buf (get-buffer-window buf)))) (delete-window win)))

(defun sidebar-files ()
  "Show the file tree in the sidebar."
  (interactive)
  (sidebar--close (magit-get-mode-buffer 'magit-status-mode))
  (treemacs-select-window))

(defun sidebar-git ()
  "Show changed files (magit status) in the sidebar, like vscode's source control."
  (interactive)
  (when (eq (treemacs-current-visibility) 'visible)
    (delete-window (treemacs-get-local-window)))
  ;; dedicated, so files opened from it land in the editor instead of the narrow sidebar
  (let ((magit-display-buffer-function
         (lambda (buf)
           (display-buffer buf `(display-buffer-in-side-window
                                 (side . right) (window-width . ,treemacs-width) (dedicated . t))))))
    (magit-status-setup-buffer (sidebar--root))))

(defun sidebar-history ()
  "Open the branch graph of all commits in the editor, like vscode's git graph."
  (interactive)
  (let ((default-directory (sidebar--root)))
    (magit-log-all '("--graph" "--decorate" "-n500"))))

(defun sidebar--tab (label cmd active)
  (propertize (format " %s " label)
              'face (if active 'tab-bar-tab 'tab-bar-tab-inactive)
              'mouse-face 'highlight
              'local-map (define-keymap "<header-line> <mouse-1>" cmd)))

(defun sidebar--tabs (active)
  (setq-local header-line-format
              (list (sidebar--tab "Files" #'sidebar-files (eq active 'files))
                    (sidebar--tab "Git" #'sidebar-git (eq active 'git))
                    (sidebar--tab "History" #'sidebar-history nil))))

(add-hook 'treemacs-mode-hook (lambda () (sidebar--tabs 'files)))
(add-hook 'magit-status-mode-hook (lambda () (sidebar--tabs 'git)))

(provide 'sidebar)
;;; sidebar.el ends here
