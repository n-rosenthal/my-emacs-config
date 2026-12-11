;;; tid/delete.el --- remoção de registros do banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Soft delete (padrão) marca deleted_p = 1, sem apagar a linha —
;; preserva o TID, o histórico (§17) e qualquer referência de outro
;; registro via parent_id. Purge (§6.2) apaga de fato, e com ele as
;; tags (via ON DELETE CASCADE, §1.5).

;;; CODE:
(require 'cl-lib)
(require 'tid/record)
(require 'tid/database)
(require 'tid/query)

(defun tid-delete (db id)
  "Soft delete: marca ID como removido, sem apagar a linha."

  (unless (tid-db-exists-p db id)
    (error "Registro inexistente: %s" id))

  (sqlite-execute
   db
   "UPDATE tid_records SET deleted_p = 1, updated_at = ? WHERE id = ?"
   (list (tid--time-to-sql (current-time)) id))

  (tid-find db id))

(defun tid-restore (db id)
  "Desfaz um soft delete."

  (unless (tid-db-exists-p db id)
    (error "Registro inexistente: %s" id))

  (sqlite-execute
   db
   "UPDATE tid_records SET deleted_p = 0, updated_at = ? WHERE id = ?"
   (list (tid--time-to-sql (current-time)) id))

  (tid-find db id))

(defun tid-db-deleted-p (db id)
  "Retorna t se ID existe e está marcado como removido."

  (let ((row
         (sqlite-select
          db
          "SELECT deleted_p FROM tid_records WHERE id = ?"
          (list id))))

    (and row (= (caar row) 1))))

(defun tid-purge (db id)
  "Remove definitivamente o registro ID e suas tags."

  (unless (tid-db-exists-p db id)
    (error "Registro inexistente: %s" id))

  ;; ON DELETE CASCADE (§1.5) cuida de tid_tags; tid_history (§17) fica
  ;; de propósito, como trilha de um objeto que já não existe mais.
  (sqlite-execute
   db
   "DELETE FROM tid_records WHERE id = ?"
   (list id))

  t)

(provide 'tid/delete)
;;; tid-delete.el ends here
