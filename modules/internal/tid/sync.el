;;; tid/sync.el --- sincronização entre Org-roam e o banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Garante que toda nota Org-roam visitada/criada tenha um registro
;; tid correspondente, com file/title/tags/content-hash em dia.
;; Depende de org-roam, ao contrário do resto do sistema.

;;; CODE:
(require 'tid)

(eval-when-compile
  (require 'cl-lib))

(declare-function org-roam-node-list "org-roam")
(declare-function org-roam-node-id "org-roam")
(declare-function org-roam-node-file "org-roam")

(defcustom tid-sync-default-doctype "Note"
  "TYPE usado quando uma nota não declara DOCTYPE (nem próprio, nem herdado)."
  :type 'string)

(defun tid-sync--doctype-at-point ()
  "Retorna o DOCTYPE efetivo para o ponto atual, com herança do arquivo."

  (or (org-entry-get (point) "DOCTYPE" 'inherit)
      tid-sync-default-doctype))

(defun tid-sync--content-hash-at-point ()
  "sha1 do corpo do heading/arquivo sob o ponto. Ver `content-hash', § 1.2."

  (secure-hash
   'sha1
   (save-restriction
     (org-narrow-to-subtree)
     (buffer-substring-no-properties (point-min) (point-max)))))

(defun tid-sync--ensure-record ()
  "Garante que o nó Org-roam sob o ponto tenha um registro tid atualizado.

Cria o registro na primeira visita. Em visitas seguintes, só escreve
no banco se `content-hash' mudou — evita gerar entradas de histórico
(§17) e disparar hooks (§9) por um `save' que não alterou nada de
fato."

  (when-let* ((node (org-roam-node-at-point))
              (roam-id (org-roam-node-id node)))

    (let* ((doctype (tid-sync--doctype-at-point))
           (hash (tid-sync--content-hash-at-point))
           (existing (tid-get-by-roam-id roam-id)))

      (if (null existing)

          (tid-create-record
           doctype roam-id
           :file (org-roam-node-file node)
           :title (org-roam-node-title node)
           :level (org-roam-node-level node)
           :content-hash hash)

        (unless (equal (tid-content-hash existing) hash)

          (tid-update-record
           (tid-id existing)
           :type doctype
           :file (org-roam-node-file node)
           :title (org-roam-node-title node)
           :level (org-roam-node-level node)
           :content-hash hash))))))

(defun tid-sync-prune-missing-files ()
  "Marca como removidos (soft delete) registros cujo arquivo sumiu do disco."

  (dolist (record (tid-records tid-db))

    (when (and (tid-file record)
               (not (tid-db-deleted-p tid-db (tid-id record)))
               (not (file-exists-p (tid-file record))))

      (tid-delete-record (tid-id record)))))

(defun tid-sync-setup ()
  "Registra os hooks que mantêm o banco tid sincronizado com Org-roam."

  (add-hook 'org-roam-post-node-insert-hook
            (lambda (&rest _) (tid-sync--ensure-record)))

  (add-hook 'before-save-hook #'tid-sync--ensure-record))

(defun tid-sync-reconcile-all ()
  "Sincroniza o banco tid com a vault inteira do Org-roam.

Mais caro que a sincronização por visita, mas cobre notas nunca
abertas nesta sessão — útil após um `git pull' ou qualquer edição
feita fora do Emacs. Uso recomendado: manualmente, ou uma vez ao
iniciar o Emacs, não em hooks de alta frequência."

  (dolist (node (org-roam-node-list))

    (org-roam-with-file (org-roam-node-file node) nil

      (goto-char (org-roam-node-point node))

      (tid-sync--ensure-record)))

  (tid-sync-prune-missing-files))

(provide 'tid/sync)
;;; tid-sync.el ends here
