;;; projects/notes.el --- Criação de notas org-roam com tags de projeto -*- lexical-binding: t; -*-

(require 'org)
(require 'projects/config)   ; para my/project-choices, my/project-choice-to-tag, my/zettelkasten-id

;; Template e macro para uma nova NOTA DE ESTUDOS
;; ------------------------------------------------------------------
;; Nota de estudos
;; ------------------------------------------------------------------
;; As funções abaixo são intencionalmente pequenas e, exceto pelas duas
;; que fazem prompt (`read-string'), são puras: recebem valores e
;; devolvem strings, sem tocar em buffer, arquivo ou banco. Só
;; `my/new-study-note' de fato produz efeitos colaterais (I/O).
 
(defun my/study-note-read-tags ()
  "Pede TAGS ao usuário e devolve no formato org `:tag1:tag2:'.
Aceita entrada separada por espaço ou vírgula."
  (let* ((raw  (read-string "Tags (separadas por espaço): "))
         (tags (split-string raw "[ ,]+" t)))
    (if tags (concat ":" (mapconcat #'identity tags ":") ":") "")))
 
(defun my/study-note-read-aliases ()
  "Pede ALIASES ao usuário e devolve como lista de strings entre aspas,
separadas por espaço (formato que o org-roam espera), ex:
\"Redes Neurais\" \"NN\"."
  (let* ((raw     (read-string "Aliases (separados por vírgula): "))
         (aliases (split-string raw "," t "[ \t]+")))
    (mapconcat (lambda (a) (format "\"%s\"" a)) aliases " ")))
 
(defun my/study-note-slug (title)
  "Converte TITLE em um slug apto a nome de arquivo."
  (downcase (replace-regexp-in-string "[^a-z0-9]+" "-" title)))
 
(defun my/study-note-properties-drawer (id zid aliases tags)
  "Monta o drawer :PROPERTIES: da nota de estudos.
STATUS sempre começa em WAITING; SYNC sempre começa em nil."
  (format ":PROPERTIES:
:ID:       %s
:ZID:      %s
:ALIASES:  %s
:DOCTYPE:  STUDY-NOTE
:TAGS:     %s
:SYNC:     nil
:STATUS:   WAITING
:END:\n"
          id zid aliases tags))
 
(defun my/study-note-header (title export-file-name export-title)
  "Monta o cabeçalho #+title/#+author/#+EXPORT_* da nota de estudos."
  (format "#+title:            %s
#+author:           n-rosenthal
#+EXPORT_FILE_NAME: %s
#+EXPORT_TITLE:     %s\n\n"
          title export-file-name export-title))
 
(defun my/study-note-logbook (&optional time)
  "Monta a seção inicial de logbook, com timestamp TIME (ou o atual)."
  (format "** =logbook=\n*** <%s>\n"
          (format-time-string "%Y-%m-%d %a %H:%M" time)))
 
(defun my/study-note-content (id zid title aliases tags export-file-name export-title)
  "Monta o conteúdo completo (string) da nota de estudos."
  (concat (my/study-note-properties-drawer id zid aliases tags)
          (my/study-note-header title export-file-name export-title)
          (my/study-note-logbook)))
 
(defun my/new-study-note ()
  "Cria nova nota de estudos org-roam (DOCTYPE STUDY-NOTE, STATUS WAITING)."
  (interactive)
  (let* ((zid             (my/zettelkasten-id))
         (title           (read-string "Título da nota: "))
         (aliases         (my/study-note-read-aliases))
         (tags            (my/study-note-read-tags))
         (slug            (my/study-note-slug title))
         (id              (org-id-new))
         (export-title    title)
         (export-filename slug)
         (file            (expand-file-name
                            (format "%s-%s.org" zid slug)
                            org-roam-directory))
         (content         (my/study-note-content
                            id zid title aliases tags export-filename export-title)))
    (find-file file)
    (insert content)
    (save-buffer)
    (org-roam-db-sync)
    (message "Nota de estudos criada: %s" title)))


;; Cria uma nova nota org-roam associada a um projeto
(defun my/new-project-note ()
  "Cria nova nota org-roam com tag de projeto escolhida interativamente."
  (interactive)
  (let* ((choice  (completing-read "Projeto: " (my/project-choices) nil t))
         (tag     (my/project-choice-to-tag choice))
         (zid     (my/zettelkasten-id))
         (title   (read-string "Título da nota: "))
         (aliases (read-string "Aliases?:       "))
         (slug    (downcase (replace-regexp-in-string "[^a-z0-9]+" "-" title)))
         (file    (expand-file-name
                   (format "%s-%s.org" zid slug)
                   org-roam-directory)))
    (find-file file)
    (insert (format ":PROPERTIES:\n:ID:       %s\n:aliases:  %s\n:projeto:  %s\n:zid:      %s\n:END:\n#+title: %s\n#+filetags: :%s:draft:\n\n"
                    (org-id-new) aliases tag zid title tag))
    (org-roam-db-sync)
    (message "Nota criada: %s [projeto: %s]" title choice)))

;; Atalho: criar nota de projeto
(global-set-key (kbd "C-c r p") #'my/new-project-note)

;; Macro: criar nota de estudo
(global-set-key (kbd "C-c r s") #'my/new-study-note)

(provide 'projects/notes)
;;; projects/notes.el ends here
