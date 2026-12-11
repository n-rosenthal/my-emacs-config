;;; entries.el --- Entradas do ego-journal integradas ao ZID -*- lexical-binding: t; -*-
;;; Commentary:
;;;   Criação e navegação de entradas (sub-headlines de timestamp) dentro da
;;;   seção "Entradas" do arquivo de journal diário.
;;;   Integrado ao sistema ZID para rastreamento de tamanho e metadados.

;;; Code:

(require 'org)
(require 'org-id)
(require 'journal/config)
(require 'zid)                     ; funções zid-now, zid-create-record, etc.

(defun journal--find-entries-headline ()
  "Retorna a posição da headline 'Entradas' (ou `ego/section-entries`)."
  (let ((section-name (or ego/section-entries "Entradas")))
    (save-excursion
      (goto-char (point-min))
      (if (re-search-forward (format "^\\*+ +%s$" (regexp-quote section-name)) nil t)
          (point)
        (error "Seção '%s' não encontrada no buffer" section-name)))))

;;; ------------------------------------------------------------
;;; Tamanho de entrada (bytes)
;;; ------------------------------------------------------------

(defun journal-entry--size (entry)
  "Retorna o tamanho aproximado em bytes da entrada ENTRY.
ENTRY pode ser:
- Um elemento Org (headline) – usa :begin e :end.
- Um número (posição de ponto) – calcula do ponto até o fim da subárvore ou linha.
- Um buffer – usa `buffer->bytes` (definido em zid-lib.el).
- Uma string – assume conteúdo da entrada."
  (cond
   ((and (fboundp 'org-element-type) (org-element-type entry))
    (let ((beg (org-element-property :begin entry))
          (end (org-element-property :end entry)))
      (- end beg)))
   ((integerp entry)
    (save-excursion
      (goto-char entry)
      (if (derived-mode-p 'org-mode)
          (let ((end (if (org-at-heading-p)
                         (or (org-end-of-subtree t t) (point-max))
                       (line-end-position))))
            (- end entry))
        (- (line-end-position) entry))))
   ((or (bufferp entry) (stringp entry))
    (buffer->bytes entry))
   ((stringp entry)
    (length entry))
   (t
    (error "Erro (journal-entry--size()): entrada inválida – %S" entry))))

;;; ------------------------------------------------------------
;;; Criação de nova entrada (integrada ao ZID)
;;; ------------------------------------------------------------
(defun journal-entry--new ()
  "Cria nova entrada de diário sob a seção 'Entradas'."
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "Não está em um buffer Org-mode"))

  (let* ((entry-org-id (org-id-new))
         (entry-zid (zid-now))
         (heading (format-time-string "** %H:%M"))
         (created (format-time-string "[%Y-%m-%d %H:%M]"))
         (drawer (format
                  "\n:PROPERTIES:\n:ID:       %s\n:ZID:      %s\n:CREATED:  %s\n:TYPE:      JournalEntry\n:END:\n"
                  entry-org-id entry-zid created)))

    ;; Vai para o fim da seção "Entradas"
    (goto-char (ego/find-headline ego/section-entries))
    (org-end-of-subtree t t)
    (unless (bolp) (insert "\n"))

    ;; Insere o título e o drawer
    (insert heading)
    (insert drawer)

    ;; Registra no sistema ZID
    (zid-create-record "Journal/EntryType" 0
                       (format "Entrada %s" entry-zid)
                       (concat "org-id:" entry-org-id))

    (when (fboundp 'zid-log)
      (zid-log 'create entry-zid
               (format "Criada entrada de diário com org-id %s" entry-org-id)))

    (message "Nova entrada com ZID %s. Use `journal-entry--update-size` após escrever." entry-zid)
    entry-zid))

(defun journal-entry--update-size ()
  "Atualiza o tamanho em bytes da entrada onde o ponto está.
Calcula a subárvore e atualiza o registro ZID correspondente."
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "Não está em um buffer Org-mode"))
  (unless (org-at-heading-p)
    (user-error "O ponto não está em uma headline de entrada"))
  
  (let* ((zid-prop (org-entry-get (point) "ZID"))
         (beg (point))
         (end (save-excursion (org-end-of-subtree t t) (point)))
         (size (- end beg))
         (record (when (boundp 'zid-global-trie)
                   (zid-trie-lookup zid-global-trie zid-prop))))
    
    (unless zid-prop
      (user-error "Esta entrada não possui propriedade ZID"))
    (unless record
      (user-error "Registro ZID %s não encontrado na base" zid-prop))
    
    (zid-update-size zid-prop size)
    
    ;; Atualiza descrição com a primeira linha do conteúdo
    (let ((content-start (save-excursion
                           (forward-line 1)
                           (skip-chars-forward " \t\n")
                           (point)))
          (content-end (save-excursion
                         (goto-char end)
                         (skip-chars-backward " \t\n")
                         (point)))
          (first-line ""))
      (when (< content-start content-end)
        (save-excursion
          (goto-char content-start)
          (setq first-line (buffer-substring-no-properties content-start (line-end-position)))))
      (when (not (string-empty-p first-line))
        (let ((new-desc (truncate-string-to-width first-line 60 nil nil "...")))
          (zid-update-metadata zid-prop new-desc (zid-record-referencia record)))))
    
    (message "Tamanho da entrada %s atualizado: %d bytes" zid-prop size)))

(defun journal-update-all-sizes ()
  "Atualiza o tamanho de todas as entradas de diário no documento atual."
  (interactive)
  (save-excursion
    (goto-char (point-min))
    (while (re-search-forward "^\\*\\* " nil t)
      (beginning-of-line)
      (journal-entry--update-size))))

;; Opcional: atualizar automaticamente ao salvar o buffer
;; (add-hook 'after-save-hook #'journal-update-all-sizes)

;;; ------------------------------------------------------------
;;; Interface compatível com o módulo journal/config
;;; ------------------------------------------------------------

;; Função principal que deve ser chamada por `ego/journal-new-entry`.
;; Ela usa `ego/journal-open` (definido em journal/config) para garantir
;; que o arquivo do dia está aberto, e então cria a entrada.

(defun ego/journal-new-entry ()
  "Cria nova entrada no journal usando a seção correta."
  (interactive)
  (if (fboundp 'ego/journal-open)
      (funcall 'ego/journal-open)
    (user-error "A função `ego/journal-open` não está definida."))
  (journal-entry--new))

;; Opcional: manter alias para a função antiga (caso algum código a referencie)
(defalias 'journal-entry--new-legacy 'journal-entry--new)

;;; ------------------------------------------------------------
;;; Inicialização silenciosa
;;; ------------------------------------------------------------

(provide 'journal/entries)
;;; entries.el ends here
