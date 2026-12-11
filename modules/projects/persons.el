;;; projects/persons.el --- Notas para pessoas (históricas e contatos) -*- lexical-binding: t; -*-

(require 'org)
(require 'projects/config)  ; para my/zettelkasten-id

(defvar my/vault-people-dir
  (expand-file-name "vault/people/" "~/org/roam/")
  "Diretório onde as notas de pessoas do vault são armazenadas.")

;; Garante que o diretório existe
(defun my/vault--ensure-dir ()
  "Cria `my/vault-people-dir` se não existir."
  (unless (file-directory-p my/vault-people-dir)
    (make-directory my/vault-people-dir t)))

;; Slug a partir do nome (minúsculas, hífens)
(defun my/vault--slug (name)
  "Converte NAME em slug para nome de arquivo."
  (downcase (replace-regexp-in-string "[^a-z0-9]+" "-" (string-trim name))))

;; Template para pessoa histórica / autora
(defun my/vault--template-historical (name aliases birth death area notes bibliography)
  "Gera conteúdo para nota de pessoa histórica ou autora."
  (let* ((zid     (my/zettelkasten-id))
         (id      (org-id-new))
         (cdate   (format-time-string "%Y-%m-%d %H:%M")))
    (concat
     ":PROPERTIES:\n"
     ":ID:       " id "\n"
     ":ZID:      " zid "\n"
     ":CREATED:  " cdate "\n"
     ":NAME:     " name "\n"
     (if (not (string-empty-p aliases)) (format ":ALIASES:  %s\n" aliases) "")
     ":TYPE:     historical\n"
     (if (not (string-empty-p birth))  (format ":BIRTH:    %s\n" birth) "")
     (if (not (string-empty-p death))  (format ":DEATH:    %s\n" death) "")
     (if (not (string-empty-p area))   (format ":AREA:     %s\n" area) "")
     ":END:\n"
     "#+title: " name "\n"
     (if (not (string-empty-p aliases)) (format "#+roam_aliases: %s\n" aliases) "")
     "#+filetags: :vault:people:historical:\n\n"
     "* Notas\n\n"
     (if (not (string-empty-p notes)) (concat notes "\n\n") "")
     "* Bibliografia\n\n"
     (if (not (string-empty-p bibliography)) (concat bibliography "\n\n") "")
     "* Referências\n\n")))

;; Template para contato pessoal (com :ORGANIZATION: e :LOCATION:)
(defun my/vault--template-contact (name aliases organization location status birthday notes)
  "Gera conteúdo para nota de contato pessoal."
  (let* ((zid     (my/zettelkasten-id))
         (id      (org-id-new))
         (cdate   (format-time-string "%Y-%m-%d %H:%M"))
         (status-val (cond ((string= status "active") "active")
                           ((string= status "occasional") "occasional")
                           (t "inactive"))))
    (concat
     ":PROPERTIES:\n"
     ":ID:       " id "\n"
     ":ZID:      " zid "\n"
     ":CREATED:  " cdate "\n"
     ":NAME:     " name "\n"
     (if (not (string-empty-p aliases)) (format ":ALIASES:  %s\n" aliases) "")
     ":TYPE:     contact\n"
     (if (not (string-empty-p organization)) (format ":ORGANIZATION: %s\n" organization) "")
     (if (not (string-empty-p location))     (format ":LOCATION: %s\n" location) "")
     (if (not (string-empty-p status-val))   (format ":STATUS:   %s\n" status-val) "")
     (if (not (string-empty-p birthday))     (format ":BIRTHDAY: %s\n" birthday) "")
     ":END:\n"
     "#+title: " name "\n"
     (if (not (string-empty-p aliases)) (format "#+roam_aliases: %s\n" aliases) "")
     "#+filetags: :vault:people:contact:\n\n"
     "* Notas\n\n"
     (if (not (string-empty-p notes)) (concat notes "\n\n") "")
     "* Interações\n\n"
     "* Referências\n\n")))

;; Função principal para criar nova nota (escolhe template)
;;;###autoload
(defun my/vault-new-person ()
  "Cria uma nova nota para uma pessoa (histórica ou contato)."
  (interactive)
  (my/vault--ensure-dir)
  (let* ((type (completing-read "Tipo de pessoa: "
                                '("historical (author/thinker)" "contact (known personally)")
                                nil t))
         (is-historical (string-prefix-p "historical" type))
         (name (read-string "Nome completo: "))
         (aliases (read-string "Aliases (separados por vírgula, opcional): "))
         (slug (my/vault--slug name))
         (file (expand-file-name (format "%s.org" slug) my/vault-people-dir)))
    (when (file-exists-p file)
      (if (y-or-n-p (format "Arquivo %s já existe. Sobrescrever? " file))
          (message "Sobrescrevendo...")
        (user-error "Operação cancelada")))
    (if is-historical
        (let* ((birth (read-string "Ano de nascimento (opcional): "))
               (death (read-string "Ano de falecimento (opcional): "))
               (area  (read-string "Área de atuação (ex.: filosofia, cs): "))
               (notes (read-string "Notas iniciais (opcional): "))
               (bib   (read-string "Bibliografia (opcional, uma linha ou deixe em branco): ")))
          (with-temp-file file
            (insert (my/vault--template-historical name aliases birth death area notes bib))))
      ;; contato pessoal
      (let* ((org    (read-string "Organização / empresa (opcional): "))
             (loc    (read-string "Local / cidade (opcional): "))
             (status (completing-read "Status do contato: "
                                      '("active" "occasional" "inactive") nil t "active"))
             (bday   (read-string "Aniversário (DD/MM ou YYYY-MM-DD, opcional): "))
             (notes  (read-string "Notas iniciais (opcional): ")))
        (with-temp-file file
          (insert (my/vault--template-contact name aliases org loc status bday notes)))))
    (when (fboundp 'org-roam-db-sync)
      (org-roam-db-sync))
    (find-file file)
    (message "✓ Nota para '%s' criada em %s" name file)))

;; Abrir nota existente de pessoa (usando completion)
;;;###autoload
(defun my/vault-open-person ()
  "Abre uma nota de pessoa existente no vault/people/ via completion."
  (interactive)
  (my/vault--ensure-dir)
  (let* ((files (directory-files my/vault-people-dir t "\\.org$"))
         (names (mapcar (lambda (f) (file-name-base f)) files)))
    (if (null names)
        (message "Nenhuma nota de pessoa encontrada em %s" my/vault-people-dir)
      (let ((choice (completing-read "Pessoa: " names nil t)))
        (when choice
          (find-file (expand-file-name (concat choice ".org") my/vault-people-dir)))))))

;; Atalhos globais
(global-set-key (kbd "C-c v p") #'my/vault-new-person)
(global-set-key (kbd "C-c v o") #'my/vault-open-person)

(provide 'projects/persons)
;;; projects/persons.el ends here
