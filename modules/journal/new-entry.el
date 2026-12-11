;;; journal/new-entry.el --- Entradas do ego-journal -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(require 'org-id)
(require 'zid)

(defun journal-entry--size (entry)
  "Retorna o tamanho aproximado em bytes da entrada ENTRY.
ENTRY pode ser:
- Um elemento Org (headline) – usa :begin e :end.
- Um número (posição de ponto) –
   calcula do ponto até o fim da subárvore ou linha.
- Um buffer – usa `buffer->bytes`.
- Uma string – assume conteúdo da entrada."
  (cond
   ;; Caso 1: elemento Org (usado pelo org-element)
   ((and (fboundp 'org-element-type) (org-element-type entry))
    (let ((beg (org-element-property :begin entry))
          (end (org-element-property :end entry)))
      (- end beg)))
   ;; Caso 2: posição de ponto (ex.: (point))
   ((integerp entry)
    (save-excursion
      (goto-char entry)
      (if (derived-mode-p 'org-mode)
          (let ((end (if (org-at-heading-p)
                         (or (org-end-of-subtree t t) (point-max))
                       (line-end-position))))
            (- end entry))
        ;; Modo não-Org: até o fim da linha
        (- (line-end-position) entry))))
   ;; Caso 3: buffer ou nome de buffer
   ((or (bufferp entry) (stringp entry))
    (buffer->bytes entry))
   ;; Caso 4: string
   ((stringp entry)
    (length entry))
   (t
    (error "Erro (journal-entry--size): entrada inválida – %S" entry))))


(defun journal-entry--new ()
  "Cria uma nova entrada de diário. Gera um novo org-id e um novo zid.
Armazena o objeto como um registro-zid de tamanho nulo.
Aponta o cursor para o local de escrita.
Espera que o usuário aplique `journal-entry--update-size()` após escrever."
  (interactive)
  ;; Verifica se o documento é um arquivo org-mode
  (unless (derived-mode-p 'org-mode)
    (user-error "Erro (journal-entry--new(): não está em um buffer Org-mode"))

  ;; Obtém org-id, zid, tempo atual e formata o título da journal-entry
  (let* ((entry-org-id (org-id-new))
         (entry-zid (zid-now))
         (current-time (format-time-string "%Y-%m-%d %H:%M"))
         (heading (format-time-string "** %H:%M")))
    
    ;; Garantir que estamos no final do buffer e criar a nova entrada
    (goto-char (point-max))
    (insert heading "\n")
    (org-id-get-create)   ; cria a propriedade ID
    (org-set-property "ID" entry-org-id)
    (org-set-property "ZID" entry-zid)
    (org-set-property "CREATED" (format-time-string "[%Y-%m-%d %H:%M]"))
    (insert "\n")
    
    ;; Registrar no sistema ZID
    ;; Usamos o tipo "Journal/EntryType", descrição vazia (será atualizada depois),
    ;; referência = org-id para localização futura.
    (zid-create-record "Journal/EntryType" 0
                       (format "Entrada de diário %s" entry-zid)
                       (concat "org-id:" entry-org-id))
    
    ;; Log personalizado (opcional)
    (zid-log 'create entry-zid (format "(zid-log) [%s] criada entrada de diário com org-id %s" current-time entry-org-id))
    
    ;; Posiciona o cursor para o usuário escrever o conteúdo
    (forward-line -1)
    (end-of-line)
    (insert "\n  ")
    (message "Nova entrada de diário criada com ZID %s. Escreva o conteúdo e depois execute `journal-entry--update-size`." entry-zid)
    entry-zid))

(defun journal-entry--update-size ()
  "Atualiza o tamanho em bytes da entrada de diário atual (onde o ponto está).
Calcula o tamanho da subárvore a partir da headline atual e atualiza o registro ZID correspondente."
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "Não está em um buffer Org-mode"))
  (unless (org-at-heading-p)
    (user-error "O ponto não está em uma headline de entrada"))
  
  (let* ((zid-prop (org-entry-get (point) "ZID"))
         (beg (point))
         (end (save-excursion
                (org-end-of-subtree t t)
                (point)))
         (size (- end beg))
         (record (zid-trie-lookup zid-global-trie zid-prop)))
    
    (unless zid-prop
      (user-error "Esta entrada não possui propriedade ZID"))
    (unless record
      (user-error "Registro ZID %s não encontrado na base" zid-prop))
    
    ;; Atualiza o tamanho no registro
    (zid-update-size zid-prop size)
    
    ;; Opcional: também atualiza a descrição com as primeiras palavras do conteúdo
    (let ((content-start (save-excursion
                           (forward-line 1)
                           (skip-chars-forward " \t\n")
                           (point)))
          (content-end (save-excursion
                         (goto-char end)
                         (backward-char)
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
  (save-excursion
    (goto-char (point-min))
    (while (re-search-forward "^\\*\\* .+$" nil t)
      (journal-entry--update-size))))
;; (add-hook 'after-save-hook #'journal-update-all-sizes)


;; 1. Test Org ID
(let ((my-new-id (org-id-new)))
  (message "Generated Org ID: %s" my-new-id))

;; 2. Test ZID directly (Note the parentized function call)
(message "Generated ZID directly: %s" (zid-now))

;; 3. Test ZID inside local variable assignment
(let ((z (zid-now)))
  (message "Generated ZID from variable: %s" z))

(provide 'new-entry)
;;; new-entry.el ends here
