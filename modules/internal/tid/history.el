;;; tid/history.el --- trilha de auditoria para o banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Cada evento do banco (create/update/delete/restore, § 9) grava uma
;; linha em tid_history: quando, qual evento, e uma cópia serializada
;; (prin1) do registro naquele instante. Ao contrário das versões
;; anteriores, sobrevive a um reinício do Emacs.

;;; CODE:
(require 'cl-lib)
(require 'tid/hooks)
(require 'tid)

(cl-defstruct tid-history-entry
  event
  timestamp
  record)

(defun tid-history--record (event record)

  (sqlite-execute
   tid-db
   "INSERT INTO tid_history (tid_id, event, timestamp, snapshot) VALUES (?, ?, ?, ?)"
   (list
    (tid-id record)
    (symbol-name event)
    (tid--time-to-sql (current-time))
    (prin1-to-string record))))

(defun tid-history-setup ()
  "Registra a captura de histórico nos eventos do banco (§9)."

  (dolist (event '(create update delete restore))

    (tid-add-hook
     event
     (lambda (record) (tid-history--record event record)))))

(defun tid-history-for (id)
  "Retorna as entradas de histórico de ID, mais recente primeiro."

  (mapcar
   (lambda (row)
     (make-tid-history-entry
      :event (intern (nth 0 row))
      :timestamp (tid--sql-to-time (nth 1 row))
      :record (read (nth 2 row))))
   (sqlite-select
    tid-db
    "SELECT event, timestamp, snapshot FROM tid_history
     WHERE tid_id = ? ORDER BY seq DESC"
    (list id))))

(defun tid-history-clear ()
  "Descarta todo o histórico. Útil em testes (§11)."

  (sqlite-execute tid-db "DELETE FROM tid_history"))

(defun tid-history-restore (entry)
  "Restaura o registro atual para o estado capturado em ENTRY.

Reaplica type/roam-id/file/title/level/tags/todo-state/priority/
scheduled/deadline/content-hash/parent-id/metadata via
`tid-update-record', e o estado de remoção via
`tid-delete-record'/`tid-restore-record' — dispara os hooks
normalmente (§9), inclusive gerando uma nova entrada de histórico para
a própria restauração."

  (let ((snapshot (tid-history-entry-record entry)))

    (tid-update-record
     (tid-id snapshot)
     :type (tid-type snapshot)
     :roam-id (tid-roam-id snapshot)
     :file (tid-file snapshot)
     :title (tid-title snapshot)
     :level (tid-level snapshot)
     :tags (tid-tags snapshot)
     :todo-state (tid-todo-state snapshot)
     :priority (tid-priority snapshot)
     :scheduled (tid-scheduled snapshot)
     :deadline (tid-deadline snapshot)
     :content-hash (tid-content-hash snapshot)
     :parent-id (tid-parent-id snapshot)
     :metadata (tid-metadata snapshot))

    (unless (eq (tid-deleted-p snapshot)
                (tid-db-deleted-p tid-db (tid-id snapshot)))

      (if (tid-deleted-p snapshot)
          (tid-delete-record (tid-id snapshot))
        (tid-restore-record (tid-id snapshot))))

    (tid-get (tid-id snapshot))))

(defun tid-history-restore-to (id timestamp)
  "Restaura o registro ID ao estado mais recente que não seja posterior a TIMESTAMP."

  (let ((entry
         (seq-find
          (lambda (entry)
            (not (time-less-p timestamp
                               (tid-history-entry-timestamp entry))))
          (tid-history-for id))))

    (unless entry
      (error "Nenhuma entrada de histórico de %s anterior a %s" id timestamp))

    (tid-history-restore entry)))

(provide 'tid/history)
;;; tid-history.el ends here
