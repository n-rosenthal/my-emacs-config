;;; my-coding.el --- programming configuration -*- lexical-binding: t; -*-


(use-package lsp-mode
  :commands (lsp lsp-deferred)
  :hook
  (python-mode     . lsp-deferred)
  (js-mode         . lsp-deferred)
  (typescript-mode . lsp-deferred)
  :init (setq lsp-keymap-prefix "C-c l")
  :custom
  (lsp-prefer-flymake nil)
  (lsp-headerline-breadcrumb-enable nil)
  (lsp-enable-which-key-integration t)
  (lsp-idle-delay 0.3))

(use-package lsp-ui
  :commands lsp-ui-mode
  :custom
  (lsp-ui-doc-enable t)
  (lsp-ui-doc-position 'at-point)
  (lsp-ui-sideline-enable t))

(use-package treesit-auto
  :config
  (setq treesit-auto-install 'prompt)
  (global-treesit-auto-mode))

(use-package projectile
  :init (projectile-mode 1)
  :custom
  (projectile-enable-caching t)
  (projectile-completion-system 'auto)
  (projectile-switch-project-action #'projectile-dired)
  :bind-keymap ("C-c p" . projectile-command-map))

;; consult-projectile
(use-package consult-projectile
  :after (consult projectile))

;; treemacs core configuration
(use-package treemacs
  :defer t
  :init
  (with-eval-after-load 'winum
    (define-key winum-keymap (kbd "M-0") #'treemacs-select-window))
  :custom
  (treemacs-collapse-dirs                   3)
  (treemacs-deferred-git-refreshing        t)
  (treemacs-directory-name-transformer      #'identity)
  (treemacs-display-in-side-window          t)
  (treemacs-file-event-delay                2000)
  (treemacs-file-follow-delay               0.2)
  (treemacs-file-name-transformer           #'identity)
  (treemacs-follow-after-init               t)
  (treemacs-expand-after-init               t)
  (treemacs-find-workspace-method           'find-for-file-or-pick-first)
  (treemacs-git-command-line                "git")
  (treemacs-git-mode                        'deferred)
  (treemacs-git-integration-method          'all-file-status-v2)
  (treemacs-header-scroll-indicators        '(nil . "^"))
  (treemacs-hide-gitignored-files-mode      nil)
  (treemacs-indentation                     2)
  (treemacs-indentation-string              " ")
  (treemacs-is-never-other-window           nil)
  (treemacs-max-git-entries                 5000)
  (treemacs-missing-project-action          'ask)
  (treemacs-move-files-by-mouse-dragging    t)
  (treemacs-move-forward-on-expand          nil)
  (treemacs-no-png-images                   nil)
  (treemacs-no-delete-other-windows         t)
  (treemacs-project-follow-cleanup          nil)
  (treemacs-persist-file                    (expand-file-name ".cache/treemacs-persist" user-emacs-directory))
  (treemacs-position                        'left)
  (treemacs-read-string-input               'from-minibuffer)
  (treemacs-recenter-distance               0.1)
  (treemacs-recenter-after-file-follow      'always)
  (treemacs-recenter-after-tag-follow       'always)
  (treemacs-recenter-after-project-jump     'always)
  (treemacs-recenter-after-project-expand   'on-distance)
  (treemacs-litter-directories              '("/.git" "/.pc" "/.cask"))
  (treemacs-project-follow-into-home        nil)
  (treemacs-show-cursor                     nil)
  (treemacs-show-hidden-files               t)
  (treemacs-silent-filewatch                nil)
  (treemacs-silent-refresh                  nil)
  (treemacs-sorting                         'alphabetic-asc)
  (treemacs-select-when-already-in-treemacs 'move-back)
  (treemacs-space-between-root-nodes        t)
  (treemacs-tag-follow-cleanup              t)
  (treemacs-tag-follow-delay                1.5)
  (treemacs-text-scale                      nil)
  (treemacs-user-mode-line-format           nil)
  (treemacs-user-header-line-format         nil)
  (treemacs-wide-toggle-width               70)
  (treemacs-width                           35)
  (treemacs-width-increment                 1)
  (treemacs-width-is-initially-locked       t)
  (treemacs-workspace-switch-cleanup        nil)
  :bind
  (:map global-map
        ("M-0"       . treemacs-select-window)
        ("C-x t 1"   . treemacs-delete-other-windows)
        ("C-x t t"   . treemacs)
        ("C-x t d"   . treemacs-select-directory)
        ("C-x t B"   . treemacs-bookmark)
        ("C-x t C-t" . treemacs-find-file)
        ("C-x t M-t" . treemacs-find-tag)))

;; projectile integration
(use-package treemacs-projectile
  :after (treemacs projectile))

;; lsp-mode diagnostic integration (Fixed package name)
(use-package lsp-treemacs
  :after (treemacs lsp-mode)
  :config
  (lsp-treemacs-sync-mode 1))

(setq org-src-fontify-natively t)

(use-package vterm
  :commands vterm
  :custom
  (vterm-max-scrollback 10000)
  (vterm-timer-delay 0.01))

(use-package popper
  :bind (("C-`" . popper-toggle)
         ("M-`" . popper-cycle))
  :custom
  (popper-reference-buffers
   '("\\*Messages\\*" "\\*Warnings\\*" "\\*vterm\\*"
     "\\*compilation\\*" help-mode helpful-mode))
  :config (popper-mode 1))

(use-package consult-notes
  :after (consult org-roam)
  :custom
  (consult-notes-org-roam-mode t)
  :config
  (consult-notes-org-roam-register "~/org/roam"))

(use-package org-auto-tangle
  :hook (org-mode . org-auto-tangle-mode))


(provide 'my-coding)
;;; my-coding.el ends here
