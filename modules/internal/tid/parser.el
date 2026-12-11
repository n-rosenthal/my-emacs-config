;;; tid/parser.el --- parser de propriedades Org para registros tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Converte entre um heading Org (com um drawer :PROPERTIES:) e um
;; registro tid, nos dois sentidos. Usado por tid-storage-org.el.

;;; CODE:
(require 'cl-lib)
(require 'org)

(defun tid-parser-record-to-properties (record)
  "Converte RECORD numa alist de propriedades Org a inserir no heading."

  (list
   (cons "TID_ID"       (tid-id record))
   (cons "TID_TYPE"     (tid-type record))
   (cons "ID"           (or (tid-roam-id record) ""))
   (cons "TID_PARENT"   (or (tid-parent-id record) ""))
   (cons "TID_CREATED"  (format-time-string "%Y-%m-%d %H:%M:%S" (tid-created-at record)))
   (cons "TID_UPDATED"  (format-time-string "%Y-%m-%d %H:%M:%S" (tid-updated-at record)))
   (cons "TID_DELETED"  (if (tid-deleted-p record) "t" "nil"))
   (cons "TID_METADATA" (prin1-to-string (tid-metadata record)))))

(defun tid-parser-properties-to-record (props)
  "Converte PROPS (como retornado por `org-entry-properties') num registro tid."

  (make-tid
   :id         (cdr (assoc "TID_ID" props))
   :type       (cdr (assoc "TID_TYPE" props))
   :roam-id    (let ((v (cdr (assoc "ID" props))))
                 (unless (string-empty-p (or v "")) v))
   :parent-id  (let ((v (cdr (assoc "TID_PARENT" props))))
                 (unless (string-empty-p (or v "")) v))
   :created-at (date-to-time (cdr (assoc "TID_CREATED" props)))
   :updated-at (date-to-time (cdr (assoc "TID_UPDATED" props)))
   :deleted-p  (equal (cdr (assoc "TID_DELETED" props)) "t")
   :metadata   (read (or (cdr (assoc "TID_METADATA" props)) "nil"))))

(provide 'tid/parser)
;;; tid-parser.el ends here
