;;; tid/database.el --- conexão SQLite, schema e índices do banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; A partir da v2 deste sistema (ver Introdução), o banco tid é um
;; arquivo SQLite, não mais hash-tables em memória. Este módulo é
;; responsável por: abrir/fechar a conexão, garantir o schema (§1.5) e
;; os índices (§2.4), e gerar novos identificadores.

;;; CODE:
(require 'cl-lib)
(require 'sqlite)
(require 'tid/record)

(unless (sqlite-available-p)
  (error "Esta build do Emacs não tem suporte a SQLite embutido (sqlite.el)"))

(defcustom tid-db-file
  (expand-file-name "tid.sqlite" user-emacs-directory)
  "Arquivo SQLite que armazena o banco TID.

Por ficar dentro de `user-emacs-directory', já cai dentro de
`magit-directories-to-save' (ver init.el, § 19) sem configuração
adicional — mas um arquivo binário versionado por Git não gera diffs
legíveis; ver § 7 para a exportação para Org, pensada exatamente para
isso."
  :type 'file
  :group 'tid)

(defun tid--ensure-schema (db)
  "Executa o DDL de § 1.5 em DB, se as tabelas ainda não existirem."

  (sqlite-pragma db "foreign_keys = ON")

  (dolist (statement
           '("CREATE TABLE IF NOT EXISTS tid_records (
                id            TEXT PRIMARY KEY,
                type          TEXT NOT NULL,
                roam_id       TEXT UNIQUE,
                file          TEXT,
                title         TEXT,
                level         INTEGER NOT NULL DEFAULT 0,
                todo_state    TEXT,
                priority      TEXT,
                scheduled     TEXT,
                deadline      TEXT,
                content_hash  TEXT,
                parent_id     TEXT REFERENCES tid_records(id),
                created_at    TEXT NOT NULL,
                updated_at    TEXT NOT NULL,
                deleted_p     INTEGER NOT NULL DEFAULT 0,
                metadata      TEXT
              )"
             "CREATE TABLE IF NOT EXISTS tid_tags (
                tid_id TEXT NOT NULL REFERENCES tid_records(id) ON DELETE CASCADE,
                tag    TEXT NOT NULL,
                PRIMARY KEY (tid_id, tag)
              )"
             "CREATE TABLE IF NOT EXISTS tid_history (
                seq       INTEGER PRIMARY KEY AUTOINCREMENT,
                tid_id    TEXT NOT NULL,
                event     TEXT NOT NULL,
                timestamp TEXT NOT NULL,
                snapshot  TEXT NOT NULL
              )"
             "CREATE INDEX IF NOT EXISTS idx_tid_records_type      ON tid_records(type)"
             "CREATE INDEX IF NOT EXISTS idx_tid_records_parent_id ON tid_records(parent_id)"
             "CREATE INDEX IF NOT EXISTS idx_tid_records_file      ON tid_records(file)"
             "CREATE INDEX IF NOT EXISTS idx_tid_records_type_parent ON tid_records(type, parent_id)"
             "CREATE INDEX IF NOT EXISTS idx_tid_tags_tag          ON tid_tags(tag)"
             "CREATE INDEX IF NOT EXISTS idx_tid_history_tid_id    ON tid_history(tid_id)"))

    (sqlite-execute db statement)))

(defun tid-db-open (&optional file)
  "Abre (ou cria) o banco TID em FILE — padrão `tid-db-file' — e
garante o schema (§1.5). FILE pode ser \":memory:\" para um banco
efêmero, usado nos testes (§11)."

  (let ((db (sqlite-open (or file tid-db-file))))

    (tid--ensure-schema db)

    db))

(defun tid-db-close (db)
  "Fecha a conexão DB."

  (sqlite-close db))

(defun tid-db-exists-p (db id)
  "Retorna t se ID já existe em DB (incluindo registros removidos)."

  (not
   (null
    (sqlite-select
     db
     "SELECT 1 FROM tid_records WHERE id = ? LIMIT 1"
     (list id)))))

(defun tid-db-generate-id (db)
  "Gera um identificador único, no formato ZID (timestamp)."

  (let* ((base (format-time-string "%Y%m%d%H%M%S"))
         (candidate base)
         (n 1))

    (while (tid-db-exists-p db candidate)

      (setq candidate
            (format "%s-%03d"
                    base
                    n))

      (setq n
            (1+ n)))

    candidate))

(provide 'tid/database)
;;; tid-database.el ends here

(cl-defun tid-create
    (db type roam-id
        &key
        parent-id
        file
        title
        (level 0)
        tags
        todo-state
        priority
        scheduled
        deadline
        content-hash
        metadata)
  "Constrói (sem inserir) um novo registro tid. Ver tid-db-insert."

  (let ((now (current-time)))

    (make-tid

     :id (tid-db-generate-id db)
     :type type
     :roam-id roam-id
     :file file
     :title title
     :level level
     :tags tags
     :todo-state todo-state
     :priority priority
     :scheduled scheduled
     :deadline deadline
     :content-hash content-hash
     :parent-id parent-id
     :created-at now
     :updated-at now
     :deleted-p nil
     :metadata metadata)))

(defun tid--time-to-sql (time)
  "Converte TIME (formato `current-time') para TEXT ISO-8601."
  (format-time-string "%Y-%m-%dT%H:%M:%S" time))

(defun tid-db-insert (db record)
  "Insere RECORD (e suas tags) em DB, dentro de uma transação."

  (when (tid-db-exists-p db (tid-id record))
    (error "TID já existe: %s" (tid-id record)))

  (sqlite-transaction db)

  (condition-case err

      (progn

        (sqlite-execute
         db
         "INSERT INTO tid_records
            (id, type, roam_id, file, title, level, todo_state,
             priority, scheduled, deadline, content_hash, parent_id,
             created_at, updated_at, deleted_p, metadata)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
         (list
          (tid-id record)
          (tid-type record)
          (tid-roam-id record)
          (tid-file record)
          (tid-title record)
          (or (tid-level record) 0)
          (tid-todo-state record)
          (tid-priority record)
          (tid-scheduled record)
          (tid-deadline record)
          (tid-content-hash record)
          (tid-parent-id record)
          (tid--time-to-sql (tid-created-at record))
          (tid--time-to-sql (tid-updated-at record))
          (if (tid-deleted-p record) 1 0)
          (and (tid-metadata record)
               (prin1-to-string (tid-metadata record)))))

        (dolist (tag (tid-tags record))

          (sqlite-execute
           db
           "INSERT INTO tid_tags (tid_id, tag) VALUES (?, ?)"
           (list (tid-id record) tag)))

        (sqlite-commit db))

    (error
     (sqlite-rollback db)
     (signal (car err) (cdr err))))

  record)
