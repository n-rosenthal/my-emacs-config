;;; my-org.el --- Configuração do Org-mode -*- lexical-binding: t; -*-
;;; Commentary:
;;  Cobre: org core, org-roam (notas de CS, referências, projetos),
;;  org-roam-dailies (diário), org-agenda, capturas,
;;  e polimento visual (superstar, visual-fill-column).
;;; Code:

(require 'org)
(require 'org-element)

;;; ---------------------------------------------------------------------------
;;; Org core
;;; ---------------------------------------------------------------------------

(use-package org
  :ensure nil
  :hook
  (org-mode . org-indent-mode)
  (org-mode . variable-pitch-mode)
  (org-mode . (lambda () (display-line-numbers-mode -1)))

  :custom
  ;; Diretórios e arquivos
  (org-directory          "~/org")
  (org-default-notes-file "~/org/inbox.org")

  ;; Aparência
  (org-ellipsis              " ▾")
  (org-hide-emphasis-markers t)
  (org-pretty-entities       t)
  (org-startup-folded        'overview)

  ;; Desativa _ e ^ como marcadores de sub/sobrescrito nas exportações
  (org-export-with-sub-superscripts nil)

  ;; Blocos de código-fonte
  (org-src-fontify-natively          t)
  (org-src-tab-acts-natively         t)
  (org-edit-src-content-indentation  0)
  (org-confirm-babel-evaluate        nil)

  ;; Registro de alterações
  (org-log-done       'time)
  (org-log-into-drawer t)

  ;; Refile
  (org-refile-targets                     '((org-agenda-files :maxlevel . 3)))
  (org-refile-use-outline-path            t)
  (org-outline-path-complete-in-steps     nil)
  (org-refile-allow-creating-parent-nodes 'confirm)

  ;; Etiquetas (tags)
  (org-tag-alist
   '(("@work"    . ?w) ("@home"  . ?h) ("@computer" . ?c)
     ("@errands" . ?e) ("@phone" . ?p) (:newline)
     ("deep"     . ?d) ("quick"  . ?q) ("meeting"  . ?m)
     ("reading"  . ?r) ("cs"     . ?s) ("review"   . ?v)))

  ;; Prioridades
  (org-priority-highest ?A)
  (org-priority-default ?C)
  (org-priority-lowest  ?D)

  ;; Relógio (clock)
  (org-clock-persist                     'history)
  (org-clock-in-resume                    t)
  (org-clock-out-remove-zero-time-clocks  t)
  (org-clock-report-include-clocking-task t)

  ;; Babel: interpretador Python
  (org-babel-python-command "python3.14")

  :config
  ;; Apresentações em LaTeX beamer
  (require 'ox-beamer)

  (org-clock-persistence-insinuate)

  ;; Estados de TODO
  (setq org-todo-keywords
        '((sequence "TODO(t)" "NEXT(n)" "STARTED(s@/!)" "WAITING(w@/!)" "|"
                    "DONE(d!)" "CANCELLED(c@)")))

  (setq org-todo-keyword-faces
        '(("TODO"      . (:foreground "#ff6c6b" :weight bold))
          ("NEXT"      . (:foreground "#ECBE7B" :weight bold))
          ("STARTED"   . (:foreground "#c8d707" :weight bold))
          ("WAITING"   . (:foreground "#a9a1e1" :weight bold))
          ("DONE"      . (:foreground "#98be65" :weight bold))
          ("CANCELLED" . (:foreground "#5B6268" :weight bold))))

  ;; Linguagens suportadas pelo Babel
  (setq org-babel-temporary-directory (expand-file-name "~/tmp/babel"))
  (make-directory org-babel-temporary-directory t)
  (org-babel-do-load-languages
   'org-babel-load-languages
   '((emacs-lisp . t)
     (C          . t)
     (python     . t)
     (shell      . t)
     (sql        . t)
     (R          . t)
     (rust       . t))))

;;; ---------------------------------------------------------------------------
;;; Python: ambientes virtuais
;;; ---------------------------------------------------------------------------

(use-package pyvenv
  :ensure t
  :config
  ;; `pyvenv-mode' é um *global minor mode*. Habilitá-lo aqui (uma vez) é o
  ;; correto; colocá-lo num hook de org-mode faria toggle a cada buffer.
  (pyvenv-mode 1))

;;; ---------------------------------------------------------------------------
;;; Templates de captura
;;; ---------------------------------------------------------------------------

(with-eval-after-load 'org
  (setq org-capture-templates
        '(("i" "Inbox" entry
           (file "~/org/inbox.org")
           "* TODO %?\n  %U\n  %a\n"
           :empty-lines 1)

          ("m" "Reunião" entry
           (file+datetree "~/org/meetings.org")
           "* MEETING %? :meeting:\n  %U\n** Participantes\n** Notas\n** Ações\n"
           :empty-lines 1)

          ("r" "Leitura" entry
           (file "~/org/reading.org")
           "* TODO Ler: %?\n  %U\n"
           :empty-lines 1)

          ("s" "Someday/Maybe" entry
           (file "~/org/someday.org")
           "* %?\n  %U\n"
           :empty-lines 1))))

;;; ---------------------------------------------------------------------------
;;; Polimento visual
;;; ---------------------------------------------------------------------------

(use-package org-superstar
  :hook (org-mode . org-superstar-mode)
  :custom
  (org-superstar-headline-bullets-list '("◉" "○" "✸" "✿" "◆"))
  (org-superstar-item-bullet-alist     '((?- . ?•) (?+ . ?➤))))

(use-package visual-fill-column
  :hook (org-mode . visual-fill-column-mode)
  :custom
  (visual-fill-column-width       90)
  (visual-fill-column-center-text t))

;;; ---------------------------------------------------------------------------
;;; org-roam
;;; ---------------------------------------------------------------------------

(declare-function my/zettelkasten-id "my-definitions")

(use-package org-roam
  :custom
  (org-roam-directory           "~/org/roam")
  (org-roam-completion-everywhere t)
  :config
  (org-roam-db-autosync-mode))

(use-package org-roam-ui
  :after org-roam
  :custom
  (org-roam-ui-sync-theme     t)
  (org-roam-ui-follow         t)
  (org-roam-ui-update-on-save t)
  (org-roam-ui-open-on-start  nil))

(provide 'my-org)
;;; my-org.el ends here
