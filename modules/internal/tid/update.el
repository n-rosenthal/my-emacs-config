;;; tid/update.el --- atualização de registros do banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; UPDATE dinâmico: só as colunas correspondentes às chaves fornecidas
;; entram no SET. tags, quando fornecida, substitui o conjunto inteiro
;; de tags do registro (não faz merge).

;;; CODE:
(require 'cl-lib)
(require 'tid/record)
(require 'tid/database)
(require 'tid/query)

(defun tid-update
    (db
     id
     &rest args
     &key
     type
     roam-id
     file
     title
     level
     tags
     todo-state
     priority
     scheduled
     deadline
     content-hash
     parent-id
     metadata
     &allow-other-keys)
  "Atualiza o registro ID em DB. Só os campos passados via ARGS mudam."

  (unless (tid-db-exists-p db id)
    (error "Registro inexistente: %s" id))

  (let ((columns nil)
        (values nil))

    (cl-macrolet
        ((set-column (key column-name value-expr)
           `(when (plist-member args ,key)
              (push ,column-name columns)
              (push ,value-expr values))))

      (set-column :type "type" type)
      (set-column :roam-id "roam_id" roam-id)
      (set-column :file "file" file)
      (set-column :title "title" title)
      (set-column :level "level" (or level 0))
      (set-column :todo-state "todo_state" todo-state)
      (set-column :priority "priority" priority)
      (set-column :scheduled "scheduled" scheduled)
      (set-column :deadline "deadline" deadline)
      (set-column :content-hash "content_hash" content-hash)
      (set-column :parent-id "parent_id" parent-id)
      (set-column :metadata "metadata" (and metadata (prin1-to-string metadata))))

    (push "updated_at" columns)
    (push (tid--time-to-sql (current-time)) values)

    (sqlite-transaction db)

    (condition-case err

        (progn

          (sqlite-execute
           db
           (format
            "UPDATE tid_records SET %s WHERE id = ?"
            (mapconcat (lambda (c) (format "%s = ?" c)) (nreverse columns) ", "))
           (append (nreverse values) (list id)))

          (when (plist-member args :tags)

            (sqlite-execute
             db
             "DELETE FROM tid_tags WHERE tid_id = ?"
             (list id))

            (dolist (tag tags)
              (sqlite-execute
               db
               "INSERT INTO tid_tags (tid_id, tag) VALUES (?, ?)"
               (list id tag))))

          (sqlite-commit db))

      (error
       (sqlite-rollback db)
       (signal (car err) (cdr err))))

    (tid-find db id)))

(provide 'tid/update)
;;; tid-update.el ends here
