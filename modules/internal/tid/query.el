;;; tid/query.el --- consultas ao banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Cada função aqui é uma consulta SQL de leitura, mais a
;; materialização do resultado como struct(s) tid. Nenhuma função
;; deste módulo escreve no banco.

;;; CODE:
(require 'cl-lib)
(require 'tid/record)
(require 'tid/database)

(defun tid--sql-to-time (str)
  "Converte STR (TEXT ISO-8601) de volta para o formato `current-time'."
  (and str (encode-time (parse-time-string str))))

(defun tid--tags-for (db id)
  "Retorna a lista de tags de ID, em ordem alfabética."

  (mapcar
   #'car
   (sqlite-select
    db
    "SELECT tag FROM tid_tags WHERE tid_id = ? ORDER BY tag"
    (list id))))

(defun tid--row-to-record (db row)
  "Materializa ROW (uma linha de tid_records, na ordem do SELECT * usual)
como uma struct tid, populando `tags' com uma consulta a tid_tags."

  (cl-destructuring-bind
      (id type roam-id file title level todo-state priority
          scheduled deadline content-hash parent-id
          created-at updated-at deleted-p metadata)
      row

    (make-tid
     :id id
     :type type
     :roam-id roam-id
     :file file
     :title title
     :level level
     :tags (tid--tags-for db id)
     :todo-state todo-state
     :priority priority
     :scheduled scheduled
     :deadline deadline
     :content-hash content-hash
     :parent-id parent-id
     :created-at (tid--sql-to-time created-at)
     :updated-at (tid--sql-to-time updated-at)
     :deleted-p (= deleted-p 1)
     :metadata (and metadata (read metadata)))))

(defconst tid--select-columns
  "id, type, roam_id, file, title, level, todo_state, priority,
   scheduled, deadline, content_hash, parent_id, created_at,
   updated_at, deleted_p, metadata"
  "Lista de colunas na ordem que `tid--row-to-record' espera.")

(defun tid-find (db id)
  "Retorna o registro de ID, ou nil."

  (let ((rows
         (sqlite-select
          db
          (format "SELECT %s FROM tid_records WHERE id = ?" tid--select-columns)
          (list id))))

    (and rows (tid--row-to-record db (car rows)))))

(defun tid-exists-p (db id)
  (tid-db-exists-p db id))

(defun tid-find-roam-id (db roam-id)
  "Retorna o registro cujo roam-id é ROAM-ID, ou nil."

  (let ((rows
         (sqlite-select
          db
          (format "SELECT %s FROM tid_records WHERE roam_id = ?" tid--select-columns)
          (list roam-id))))

    (and rows (tid--row-to-record db (car rows)))))

(defun tid-find-type (db type)
  "Retorna todos os registros de TYPE."

  (mapcar
   (lambda (row) (tid--row-to-record db row))
   (sqlite-select
    db
    (format "SELECT %s FROM tid_records WHERE type = ?" tid--select-columns)
    (list type))))

(defun tid-find-parent (db parent-id)
  "Retorna todos os registros cujo pai possui TID PARENT-ID."

  (mapcar
   (lambda (row) (tid--row-to-record db row))
   (sqlite-select
    db
    (format "SELECT %s FROM tid_records WHERE parent_id = ?" tid--select-columns)
    (list parent-id))))

(defun tid-find-file (db file)
  "Retorna o registro associado ao caminho FILE, ou nil."

  (let ((rows
         (sqlite-select
          db
          (format "SELECT %s FROM tid_records WHERE file = ?" tid--select-columns)
          (list file))))

    (and rows (tid--row-to-record db (car rows)))))

(defun tid-find-type-and-parent (db type parent-id)
  "Retorna os registros de TYPE cujo pai é PARENT-ID."

  (mapcar
   (lambda (row) (tid--row-to-record db row))
   (sqlite-select
    db
    (format "SELECT %s FROM tid_records WHERE type = ? AND parent_id = ?"
            tid--select-columns)
    (list type parent-id))))

(defun tid-find-tag (db tag)
  "Retorna os registros marcados com TAG. Consulta nova — ver § 1.5."

  (mapcar
   (lambda (row) (tid--row-to-record db row))
   (sqlite-select
    db
    (format "SELECT %s FROM tid_records
             WHERE id IN (SELECT tid_id FROM tid_tags WHERE tag = ?)"
            tid--select-columns)
    (list tag))))

(defun tid-records (db)
  "Retorna todos os registros do banco, incluindo removidos."

  (mapcar
   (lambda (row) (tid--row-to-record db row))
   (sqlite-select
    db
    (format "SELECT %s FROM tid_records" tid--select-columns))))

(defun tid-count (db)
  "Número total de registros (incluindo removidos)."

  (caar (sqlite-select db "SELECT COUNT(*) FROM tid_records")))

(defun tid-empty-p (db)
  (= (tid-count db) 0))

(defun tid-map (db fn)
  "Aplica FN a cada registro de DB, retornando a lista de resultados."

  (mapcar fn (tid-records db)))

(defun tid-filter (records predicate)
  "Filtra RECORDS (uma lista de structs tid, não uma consulta a DB) por PREDICATE.

Mantido para compor com o resultado de outras consultas em memória —
para filtrar diretamente no banco, prefira uma consulta SQL dedicada
(ex. `tid-find-type-and-parent', `tid-find-tag')."

  (seq-filter predicate records))

(provide 'tid/query)
;;; tid-query.el ends here
