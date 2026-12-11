;;; tid/storage-org.el --- persistência do banco tid em arquivo Org -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Estratégia alternativa de persistência (ver § 7.2 para a versão em
;; Elisp puro). Delega a codificação de cada campo a tid-parser.el.

;;; CODE:
(require 'cl-lib)
(require 'org)
(require 'tid/parser)

(defcustom tid-storage-org-file
  (expand-file-name "tid-database.org" user-emacs-directory)
  "Arquivo Org utilizado para persistir o banco TID."
  :type 'file)

(defun tid-save-org (db &optional file)
  "Salva todos os registros de DB como headings Org em FILE."

  (with-temp-file (or file tid-storage-org-file)

    (org-mode)

    (dolist (record (tid-records db))

      (insert (format "* %s :%s:\n" (tid-id record) (tid-type record)))

      (let ((pom (point)))

        (dolist (prop (tid-parser-record-to-properties record))
          (org-entry-put pom (car prop) (cdr prop)))))))

(defun tid-load-org (&optional file)
  "Reconstrói um banco tid a partir do arquivo Org FILE."

  (let ((db (tid-db-create)))

    (with-temp-buffer

      (insert-file-contents (or file tid-storage-org-file))

      (org-mode)

      (org-map-entries
       (lambda ()
         (tid-db-insert
          db
          (tid-parser-properties-to-record
           (org-entry-properties nil 'standard))))))

    db))

(provide 'tid/storage-org)
;;; tid-storage-org.el ends here
