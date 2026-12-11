;;; journal/config.el --- Configuração base do ego-journal -*- lexical-binding: t; -*-
;;; Commentary:
;;;   Configuração para arquivos de journal diário (criação, abertura, registro ZID).
;;;   Integração com atividades e sistema de logs.

;;; Code:

(require 'org)
(require 'org-id)
(require 'zid)               ; registros-zid: criar, deletar, atualizar
(require 'zid-lib)           ; funções document--get-*, buffer->bytes
(require 'activities-config) ; header para tabela de atividades

;; ------------------------------------------------------------
;; Grupo de customização
;; ------------------------------------------------------------
(defgroup ego/journal nil
  "Journal + Time Tracking integrado ao General-Dynamic-Dashboard."
  :group 'org)

(defcustom ego/journal-directory "~/org/roam/journal/"
  "Diretório onde os arquivos de journal são armazenados."
  :type 'directory
  :group 'ego/journal)

(defcustom ego/journal-date-format "%Y-%m-%d"
  "Formato de data usado nos nomes de arquivo do journal."
  :type 'string
  :group 'ego/journal)

;; ------------------------------------------------------------
;; Constantes
;; ------------------------------------------------------------
(defconst ego/section-entries "Entradas"
  "Nome da headline de nível 1 que contém as entradas do journal.")

;; ------------------------------------------------------------
;; Utilitários dinâmicos da tabela de atividades
;; ------------------------------------------------------------
(defun ego/generate-dynamic-activity-header ()
  "Gera o cabeçalho da tabela de atividades baseado em `activities-columns'."
  (let* ((cols (mapcar #'symbol-name activities-columns))
         (header-row (concat "| " (mapconcat #'identity cols " | ") " |"))
         (separator-row (concat "|-" (mapconcat (lambda (_) "-------") cols "-+-") "-|")))
    (concat header-row "\n" separator-row)))

;; ------------------------------------------------------------
;; Utilitários básicos
;; ------------------------------------------------------------
(defun ego/today ()
  "Retorna a data de hoje no formato `ego/journal-date-format'."
  (format-time-string ego/journal-date-format))

(defun ego/journal-file (&optional date)
  "Retorna o caminho completo do arquivo de journal para DATE (padrão: hoje)."
  (expand-file-name
   (concat (or date (ego/today)) ".org")
   ego/journal-directory))

(defun ego/ensure-dir ()
  "Cria `ego/journal-directory' se ainda não existir."
  (unless (file-directory-p ego/journal-directory)
    (make-directory ego/journal-directory t)))

;; ------------------------------------------------------------
;; Template para novo arquivo de journal
;; ------------------------------------------------------------
(defun ego/file-template (date zid)
  "Gera o conteúdo inicial de um arquivo de journal para DATE e ZID."
  (concat
   ":PROPERTIES:\n"
   ":ID: " (org-id-new) "\n"
   ":ZID: " zid "\n"
   ":END:\n"
   "#+title: " date "\n"
   "#+filetags: :journal:\n\n"
   "* " ego/section-entries "\n\n"
   "* " activities-table-name "\n\n"
   (ego/generate-dynamic-activity-header) "\n"))

;; ------------------------------------------------------------
;; Abertura (ou criação) do journal
;; ------------------------------------------------------------
(defun ego/journal-open (&optional date)
  "Abre (ou cria) o arquivo de journal para DATE (padrão: hoje)."
  (interactive)
  (ego/ensure-dir)
  (let ((file (ego/journal-file date)))
    (unless (file-exists-p file)
      (with-temp-file file
        (insert (ego/file-template (or date (ego/today)) (zid-now)))))
    (find-file file)))

;; ------------------------------------------------------------
;; Navegação entre headlines
;; ------------------------------------------------------------
(defun ego/find-headline (title)
  "Retorna a posição do headline de nível 1 com texto TITLE."
  (goto-char (point-min))
  (re-search-forward (concat "^\\* " (regexp-quote title) "$") nil t))

(defun ego/goto-section-end (title)
  "Move o ponto para o fim da seção com headline TITLE."
  (goto-char (ego/find-headline title))
  (org-end-of-subtree t t))

;; ------------------------------------------------------------
;; Registro do documento (journal) no sistema ZID
;; ------------------------------------------------------------
(defun journal--register-document ()
  "Registra o documento atual no sistema ZID.
Cria a propriedade ZID se ausente, e registra o documento na trie."
  (when (derived-mode-p 'org-mode)
    (let ((zid (or (document--get-zid)
                   (journal-ensure-document-zid))))
      (when (and zid (boundp 'zid-global-trie) zid-global-trie
                 (not (zid-trie-lookup zid-global-trie zid)))
        (let ((id (document--get-org-id))
              (title (document--get-title)))
          (zid-create-record "Journal/DocumentType"
                             (buffer-size)
                             (format "Diário: %s" title)
                             (concat "org-id:" id))
          (when (fboundp 'zid-log)
            (zid-log 'create zid (format "Documento journal registrado: %s" title)))
          (message "Journal registrado no ZID: %s" zid))))))

(defun journal--update-document-size ()
  "Atualiza o tamanho do documento journal no registro ZID."
  (when (derived-mode-p 'org-mode)
    (let ((zid (document--get-zid)))
      (when (and zid (boundp 'zid-global-trie) zid-global-trie
                 (zid-trie-lookup zid-global-trie zid))
        (zid-update-size zid (buffer-size))
        (when (fboundp 'zid-log)
          (zid-log 'update zid (format "Tamanho do documento atualizado: %d bytes" (buffer-size))))))))

;; ------------------------------------------------------------
;; Hooks automáticos
;; ------------------------------------------------------------
(defun journal--maybe-register-on-open ()
  "Registra o documento ao abrir um arquivo do journal (se ainda não registrado)."
  (when (and (buffer-file-name)
             (string-prefix-p (expand-file-name ego/journal-directory) (buffer-file-name)))
    (journal--register-document)))

;; (add-hook 'find-file-hook #'journal--maybe-register-on-open)

(defun journal--update-doc-size-on-save ()
  "Atualiza o tamanho do documento ao salvar o arquivo do journal."
  (when (and (buffer-file-name)
             (string-prefix-p (expand-file-name ego/journal-directory) (buffer-file-name)))
    (journal--update-document-size)))

;; (add-hook 'after-save-hook #'journal--update-doc-size-on-save)

;; ------------------------------------------------------------
;; Comandos interativos (para uso manual)
;; ------------------------------------------------------------
(defun journal-register-current-document ()
  "Registra o documento atual no ZID (útil para corrigir falta de registro)."
  (interactive)
  (journal--register-document))

(defun journal-update-current-document-size ()
  "Atualiza o tamanho do documento atual no ZID."
  (interactive)
  (journal--update-document-size))

(defun journal-ensure-document-zid ()
  "Garante que o documento atual tenha uma propriedade ZID.
Se não existir, cria uma nova (com zid-now) e insere no drawer de propriedades."
  (interactive)
  (when (derived-mode-p 'org-mode)
    (save-excursion
      (goto-char (point-min))
      (let ((current-zid (document--get-zid)))
        (unless current-zid
          (let ((new-zid (zid-now)))
            (org-set-property "ZID" new-zid)
            (message "Propriedade ZID adicionada: %s" new-zid)
            new-zid))))))

(provide 'journal/config)
;;; config.el ends here
