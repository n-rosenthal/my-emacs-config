;;; my-keybindings.el --- keybindings configuration -*- lexical-binding: t; -*-
;;; Commentary:
;;  Leader key via C-SPC (global) using general.el.
;;  No Vim/evil-mode dependencies.
;;; Code:

(require 'which-key)

;; -------------------------------------------------------------------
;;  Helper: Insert Org source block
;; -------------------------------------------------------------------
(defvar ego/org-last-source-language "python"
  "Last language used for org source block insertion.")

(defun ego/org-insert-source-block ()
  "Insert an Org source block. Prompt for language (Python, R, cpp, c,
Haskell, emacs-lisp, rust). Point ends up inside the block."
  (interactive)
  (let* ((languages '("Python" "R" "cpp" "c" "Haskell" "emacs-lisp" "rust"))
         (lang (completing-read (format "Language (default %s): "
                                        ego/org-last-source-language)
                                languages nil t nil nil
                                ego/org-last-source-language)))
    (setq ego/org-last-source-language (downcase lang))
    (insert (format "#+begin_src %s\n\n#+end_src" ego/org-last-source-language))
    (forward-line -1)
    (indent-according-to-mode)))

;; -------------------------------------------------------------------
;;  General leader key setup
;; -------------------------------------------------------------------
(use-package general
  :config
  (define-prefix-command 'ego/leader-map)
  (global-set-key (kbd "C-SPC") 'ego/leader-map)

  (defmacro ego/bind (key def &optional desc)
    "Register KEY -> DEF in leader map with DESC for which-key."
    `(progn
       (define-key ego/leader-map (kbd ,key) ,def)
       ,(when desc
          `(with-eval-after-load 'which-key
             (which-key-add-key-based-replacements
               (concat "C-SPC " ,key) ,desc)))))

  ;; ================================================================
  ;;  Important files (C-SPC i)
  ;; ================================================================
  (define-prefix-command 'ego/important-files-map)
  (ego/bind "i" 'ego/important-files-map "arquivos importantes")

  (defun ego/list-emacs-config-files ()
    (let ((files '()))
      (when (file-exists-p "~/.emacs.d/init.el")
        (push "~/.emacs.d/init.el" files))
      (let ((modules-dir "~/.emacs.d/modules/"))
        (when (file-directory-p modules-dir)
          (dolist (file (directory-files modules-dir t "\\.el\\'"))
            (push file files))))
      (nreverse files)))

  (defun ego/open-emacs-config-file ()
    (interactive)
    (let* ((files (ego/list-emacs-config-files))
           (choice (completing-read "Arquivo de configuração: " files nil t)))
      (when choice (find-file choice))))

  (defun ego/list-important-files ()
    '("~/org/roam/internal/symbol-map.org"
      "~/org/roam/projects/projects.org"
      "~/org/roam/projects/lista-de-leituras.org"
      "~/org/roam/general-dynamic-dashboard.org"
      "~/org/roam/lembrar.org"
      "~/org/roam/lista-de-compras.org"
      "~/org/roam/tarefas.org"))

  (defun ego/open-important-file ()
    (interactive)
    (let* ((files (ego/list-important-files))
           (choice (completing-read "Arquivo importante: " files nil t)))
      (when choice (find-file choice))))

  (define-key ego/important-files-map (kbd "e") #'ego/open-emacs-config-file)
  (define-key ego/important-files-map (kbd "i") #'ego/open-important-file)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC i e" "emacs config files"
      "C-SPC i i" "important files"))

  ;; ================================================================
  ;;  Buffers (C-SPC b)
  ;; ================================================================
  (define-prefix-command 'ego/buffers-map)
  (ego/bind "b" 'ego/buffers-map "buffers")
  (define-key ego/buffers-map (kbd "b") #'switch-to-buffer)
  (define-key ego/buffers-map (kbd "d") #'kill-current-buffer)
  (define-key ego/buffers-map (kbd "l") #'ibuffer)
  (define-key ego/buffers-map (kbd "r") #'revert-buffer)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC b b" "switch"
      "C-SPC b d" "kill"
      "C-SPC b l" "list (ibuffer)"
      "C-SPC b r" "revert"))

  ;; ================================================================
  ;;  Files (C-SPC f)
  ;; ================================================================
  (define-prefix-command 'ego/files-map)
  (ego/bind "f" 'ego/files-map "files")
  (define-key ego/files-map (kbd "f") #'find-file)
  (define-key ego/files-map (kbd "r") #'recentf-open-files)
  (define-key ego/files-map (kbd "s") #'save-buffer)
  (define-key ego/files-map (kbd "S") #'write-file)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC f f" "find"
      "C-SPC f r" "recent"
      "C-SPC f s" "save"
      "C-SPC f S" "save as"))

  ;; ================================================================
  ;;  Windows (C-SPC w)
  ;; ================================================================
  (define-prefix-command 'ego/windows-map)
  (ego/bind "w" 'ego/windows-map "windows")
  (define-key ego/windows-map (kbd "v") #'split-window-right)
  (define-key ego/windows-map (kbd "s") #'split-window-below)
  (define-key ego/windows-map (kbd "d") #'delete-window)
  (define-key ego/windows-map (kbd "o") #'delete-other-windows)
  (define-key ego/windows-map (kbd "h") #'windmove-left)
  (define-key ego/windows-map (kbd "l") #'windmove-right)
  (define-key ego/windows-map (kbd "j") #'windmove-down)
  (define-key ego/windows-map (kbd "k") #'windmove-up)
  (define-key ego/windows-map (kbd "=") #'balance-windows)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC w v" "split →"
      "C-SPC w s" "split ↓"
      "C-SPC w d" "delete"
      "C-SPC w o" "only this"
      "C-SPC w h" "← focus"
      "C-SPC w l" "→ focus"
      "C-SPC w j" "↓ focus"
      "C-SPC w k" "↑ focus"
      "C-SPC w =" "balance"))

  ;; ================================================================
  ;;  Org (C-SPC o)
  ;; ================================================================
  (define-prefix-command 'ego/org-map)
  (ego/bind "o" 'ego/org-map "org")

  (define-key ego/org-map (kbd "a") #'org-agenda)
  (define-key ego/org-map (kbd "c") #'org-capture)
  (define-key ego/org-map (kbd "j") #'org-journal-new-entry)
  (define-key ego/org-map (kbd "b") #'ego/org-insert-source-block)  ; NEW

  ;; Daily submap
  (define-prefix-command 'ego/daily-map)
  (define-key ego/org-map (kbd "d") 'ego/daily-map)
  (define-key ego/daily-map (kbd "d") #'ego/open-today)
  (define-key ego/daily-map (kbd "w") (lambda () (interactive) (org-capture nil "dw")))
  (define-key ego/daily-map (kbd "h") (lambda () (interactive) (org-capture nil "dh")))
  (define-key ego/daily-map (kbd "n") (lambda () (interactive) (org-capture nil "dn")))

  ;; Org-roam submap
  (define-prefix-command 'ego/roam-map)
  (define-key ego/org-map (kbd "r") 'ego/roam-map)
  (define-key ego/roam-map (kbd "f") #'org-roam-node-find)
  (define-key ego/roam-map (kbd "i") #'org-roam-node-insert)
  (define-key ego/roam-map (kbd "c") #'org-roam-capture)
  (define-key ego/roam-map (kbd "b") #'org-roam-buffer-toggle)
  (define-key ego/roam-map (kbd "d") #'org-roam-dailies-goto-today)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC o a"   "agenda"
      "C-SPC o c"   "capture"
      "C-SPC o j"   "journal"
      "C-SPC o b"   "insert source block"
      "C-SPC o d"   "daily"
      "C-SPC o d d" "open today"
      "C-SPC o d w" "work block"
      "C-SPC o d h" "habit"
      "C-SPC o d n" "note"
      "C-SPC o r"   "roam"
      "C-SPC o r f" "find node"
      "C-SPC o r i" "insert link"
      "C-SPC o r c" "capture"
      "C-SPC o r b" "backlinks"
      "C-SPC o r d" "today"))

  ;; ================================================================
  ;;  Search (C-SPC s)
  ;; ================================================================
  (define-prefix-command 'ego/search-map)
  (ego/bind "s" 'ego/search-map "search")
  (define-key ego/search-map (kbd "s") #'consult-line)
  (define-key ego/search-map (kbd "f") #'consult-find)
  (define-key ego/search-map (kbd "g") #'consult-grep)
  (define-key ego/search-map (kbd "r")
	      (if (executable-find "rg") #'consult-ripgrep #'consult-grep))

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC s s" "in buffer"
      "C-SPC s f" "find file"
      "C-SPC s g" "grep"
      "C-SPC s r" "ripgrep"))

  ;; ================================================================
  ;;  Projects (C-SPC p)
  ;; ================================================================
  (define-prefix-command 'ego/project-map)
  (ego/bind "p" 'ego/project-map "project")
  (define-key ego/project-map (kbd "p") #'projectile-switch-project)
  (define-key ego/project-map (kbd "f") #'consult-projectile-find-file)
  (define-key ego/project-map (kbd "s") #'consult-projectile)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC p p" "switch"
      "C-SPC p f" "find file"
      "C-SPC p s" "search"))

  ;; ================================================================
  ;;  Tasks (C-SPC T)
  ;; ================================================================
  (define-prefix-command 'ego/tasks-leader-map)
  (ego/bind "T" 'ego/tasks-leader-map "tasks")
  (define-key ego/tasks-leader-map (kbd "n") #'ego/new-task)
  (define-key ego/tasks-leader-map (kbd "j") #'ego/tasks-sync-from-journals)
  (define-key ego/tasks-leader-map (kbd "r") #'ego/tasks-sync-from-roam)
  (define-key ego/tasks-leader-map (kbd "a") #'ego/tasks-sync-all)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC T n" "new task"
      "C-SPC T j" "sync journals"
      "C-SPC T r" "sync roam"
      "C-SPC T a" "sync all"))

  ;; ================================================================
  ;;  Toggle (C-SPC g)
  ;; ================================================================
  (define-prefix-command 'ego/toggle-map)
  (ego/bind "g" 'ego/toggle-map "toggle")
  (define-key ego/toggle-map (kbd "t") #'consult-theme)
  (define-key ego/toggle-map (kbd "l") #'display-line-numbers-mode)
  (define-key ego/toggle-map (kbd "w") #'visual-line-mode)
  (define-key ego/toggle-map (kbd "f") #'flycheck-mode)
  (define-key ego/toggle-map (kbd "s") #'whitespace-mode)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC g t" "theme"
      "C-SPC g l" "line numbers"
      "C-SPC g w" "word wrap"
      "C-SPC g f" "flycheck"
      "C-SPC g s" "whitespace"))

  ;; ================================================================
  ;;  Help (C-SPC h)
  ;; ================================================================
  (define-prefix-command 'ego/help-map)
  (ego/bind "h" 'ego/help-map "help")
  (define-key ego/help-map (kbd "f") #'helpful-callable)
  (define-key ego/help-map (kbd "v") #'helpful-variable)
  (define-key ego/help-map (kbd "k") #'helpful-key)
  (define-key ego/help-map (kbd "m") #'describe-mode)
  (define-key ego/help-map (kbd "p") #'describe-package)
  (define-key ego/help-map (kbd "i") #'info)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC h f" "function"
      "C-SPC h v" "variable"
      "C-SPC h k" "key"
      "C-SPC h m" "mode"
      "C-SPC h p" "package"
      "C-SPC h i" "info"))

  ;; ================================================================
  ;;  Quit (C-SPC q)
  ;; ================================================================
  (define-prefix-command 'ego/quit-map)
  (ego/bind "q" 'ego/quit-map "quit")
  (define-key ego/quit-map (kbd "q") #'save-buffers-kill-terminal)
  (define-key ego/quit-map (kbd "r") #'restart-emacs)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC q q" "quit emacs"
      "C-SPC q r" "restart"))

  ;; ================================================================
  ;;  AI / LLM (C-SPC a)
  ;; ================================================================
  (define-prefix-command 'ego/ai-map)
  (ego/bind "a" 'ego/ai-map "AI models")

  ;; gptel commands
  (define-key ego/ai-map (kbd "c") #'gptel)           ; chat buffer
  (define-key ego/ai-map (kbd "s") #'gptel-send)      ; send region/buffer
  (define-key ego/ai-map (kbd "r") #'gptel-rewrite)   ; rewrite region

  ;; ollama-buddy
  (define-key ego/ai-map (kbd "o") #'ollama-buddy)    ; start session
  (define-key ego/ai-map (kbd "O") #'ollama-buddy-role-transient-menu)

  ;; minuet (code completion)
  (define-key ego/ai-map (kbd "m") #'minuet-show-suggestion)
  (define-key ego/ai-map (kbd "n") #'minuet-next-suggestion)
  (define-key ego/ai-map (kbd "p") #'minuet-previous-suggestion)
  (define-key ego/ai-map (kbd "a") #'minuet-accept-suggestion)

  ;; Model switching (gptel + ollama-buddy)
  (defun ego/switch-ai-model (model)
    (interactive
     (list (completing-read "Model: "
                            '("deepseek-r1:1.5b"
                              "deepseek-coder:1.5b"
                              "deepseek-coder:6.7b"
                              "deepseek-r1:7b")
                            nil t)))
    (setq gptel-model model)
    (setq ollama-buddy-model model)
    (message "AI model switched to %s" model))
  (define-key ego/ai-map (kbd "M") #'ego/switch-ai-model)

  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC a c" "chat (gptel)"
      "C-SPC a s" "send region/buffer"
      "C-SPC a r" "rewrite region"
      "C-SPC a o" "ollama-buddy chat"
      "C-SPC a O" "ollama roles"
      "C-SPC a m" "minuet: show"
      "C-SPC a n" "minuet: next"
      "C-SPC a p" "minuet: previous"
      "C-SPC a a" "minuet: accept"
      "C-SPC a M" "switch DeepSeek model"))

  ;; ================================================================
;;  Notas / publicação (C-SPC n)
;; ================================================================
  (with-eval-after-load 'nr
    (defun ego/nr-diario-de-data ()
      (interactive)
      (nr/nova-nota-diario (org-read-date nil nil nil "Data: ")
                           (read-string "Título da entrada (opcional): ")))
 
    (defun ego/nr-capturar-diario ()
      "`org-capture' de entrada de diário, sem mexer nos seus templates."
      (interactive)
      (require 'nr-template)
      (let ((org-capture-templates (nr/capture-templates)))
        (org-capture nil "d")))
 
    (defun ego/nr-pdf-da-nota ()
      "PDF da nota atual (classe LaTeX pelo #+NOTE_TYPE:)."
      (interactive)
      (nr/indice-construir)
      (org-open-file (org-latex-export-to-pdf)))
 
    (defun ego/nr-nova-sintese (titulo tag)
      "Nova síntese TITULO agregando a TAG."
      (interactive (list (read-string "Título: ") (read-string "Tag: ")))
      (find-file (nr/criar-nota "sintese" titulo :tags (list tag))))
 
    (defun ego/nr-inserir-relacionadas ()
      "Insere o bloco dinâmico notas-relacionadas no ponto e o atualiza."
      (interactive)
      (insert "#+BEGIN: notas-relacionadas :limite 5\n#+END:\n")
      (forward-line -1)
      (org-update-dblock))
    )
 
  (define-prefix-command 'ego/notas-map)
  (ego/bind "n" 'ego/notas-map "notas")
 
  ;; criar
  (define-key ego/notas-map (kbd "n") #'nr/nova-nota)
  (define-key ego/notas-map (kbd "C") #'nr/nova-nota-conceito)
  (define-key ego/notas-map (kbd "e") #'nr/nova-nota-estudo)
  (define-key ego/notas-map (kbd "s") #'ego/nr-nova-sintese)
  (define-key ego/notas-map (kbd "d") #'nr/nova-nota-diario)
  (define-key ego/notas-map (kbd "D") #'ego/nr-diario-de-data)
  (define-key ego/notas-map (kbd "c") #'ego/nr-capturar-diario)
  ;; blocos dinâmicos
  (define-key ego/notas-map (kbd "r") #'ego/nr-inserir-relacionadas)
  (define-key ego/notas-map (kbd "u") #'nr/atualizar-dblocks)
  ;; PDF
  (define-key ego/notas-map (kbd "p") #'ego/nr-pdf-da-nota)
  (define-key ego/notas-map (kbd "m") #'nr/exportar-diario-mes)
  (define-key ego/notas-map (kbd "i") #'nr/exportar-diario)
  ;; site
  (define-key ego/notas-map (kbd "P") #'nr/publicar)
  (define-key ego/notas-map (kbd "l") #'nr/verificar-links)
  (define-key ego/notas-map (kbd "x") #'nr/indice-construir)
 
  (with-eval-after-load 'which-key
    (which-key-add-key-based-replacements
      "C-SPC n n" "nova nota (tipo)"
      "C-SPC n e" "nova nota de estudo"
      "C-SPC n C" "nova nota de conceito"
      "C-SPC n s" "nova síntese"
      "C-SPC n d" "diário: hoje"
      "C-SPC n D" "diário: outra data"
      "C-SPC n c" "capture: diário"
      "C-SPC n r" "inserir notas-relacionadas"
      "C-SPC n u" "atualizar blocos dinâmicos"
      "C-SPC n p" "PDF desta nota"
      "C-SPC n m" "PDF do diário (mês)"
      "C-SPC n i" "PDF do diário (intervalo)"
      "C-SPC n P" "publicar site"
      "C-SPC n l" "verificar links"
      "C-SPC n x" "reindexar vault"))

  ) ; end of general :config

;; -------------------------------------------------------------------
;;  which-key global settings
;; -------------------------------------------------------------------
(use-package which-key
  :demand t
  :config
  (setq which-key-idle-delay 0.4
        which-key-idle-secondary-delay 0.1
        which-key-sort-order #'which-key-prefix-then-key-order
        which-key-min-display-lines 3
        which-key-add-column-padding 2)
  (which-key-mode 1))

(provide 'my-keybindings)
;;; my-keybindings.el ends here
