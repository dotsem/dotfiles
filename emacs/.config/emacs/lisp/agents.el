;;; agents.el --- claude/codex CLIs in side terminals  -*- lexical-binding: t; -*-

(require 'eat)
(require 'project)

(defvar agent-last-buffer nil "Agent terminal that receives sent context.")

(defun agent--root ()
  (if-let* ((p (project-current))) (project-root p) default-directory))

(defun agent--show (buf)
  (select-window
   (display-buffer buf '(display-buffer-in-side-window (side . left) (window-width . 90))))
  (setq agent-last-buffer buf))

(defun agent-run (cmd)
  "Show the CMD agent for the current project, starting it if needed."
  (let* ((default-directory (agent--root))
         (name (format "%s:%s" cmd (file-name-nondirectory (directory-file-name default-directory))))
         (buf (get-buffer (format "*%s*" name))))
    (agent--show (if (get-buffer-process buf) buf (save-window-excursion (eat-make name cmd))))))

(defun agent-claude () (interactive) (agent-run "claude"))
(defun agent-codex () (interactive) (agent-run "codex"))

(defun agent-send (text)
  "Type TEXT into the last agent prompt without submitting it."
  (interactive "sSend: ")
  (unless (buffer-live-p agent-last-buffer)
    (user-error "No agent running: C-c a c (claude) or C-c a x (codex)"))
  (with-current-buffer agent-last-buffer
    (eat-term-send-string eat-terminal text))
  (agent--show agent-last-buffer))

(defun agent--ref (file)
  (concat "@" (file-relative-name file (agent--root))))

(defun agent-send-file ()
  "Send the current file, plus the region's lines when active."
  (interactive)
  (agent-send
   (if (use-region-p)
       (format "%s (lines %d-%d) " (agent--ref buffer-file-name)
               (line-number-at-pos (region-beginning)) (line-number-at-pos (region-end)))
     (concat (agent--ref buffer-file-name) " "))))

(defun agent-new-spec (what)
  (interactive "sSpec for: ")
  (agent-send (concat "Use the spec skill to write a spec for: " what)))

(defun agent-implement-spec (spec)
  (interactive
   (list (read-file-name "Spec: " (expand-file-name "docs/specs/" (agent--root)) nil t)))
  (agent-send (format "Implement the spec %s. Stop and ask if it conflicts with the code."
                      (agent--ref spec))))

(defun agent-review-diff ()
  (interactive)
  (agent-send "Review the uncommitted changes (git diff) for bugs and missing tests."))

(defvar-keymap agent-map
  "c" #'agent-claude
  "x" #'agent-codex
  "f" #'agent-send-file
  "t" #'agent-send
  "n" #'agent-new-spec
  "s" #'agent-implement-spec
  "r" #'agent-review-diff)

(provide 'agents)
;;; agents.el ends here
