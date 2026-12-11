;;; tid/export-org.el --- exportação legível do banco tid para Org -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Via de mão única (banco -> arquivo .org), para diff em Git e
;; leitura humana. Não é lida de volta pelo sistema — para isso, o
;; banco (tid-db-file, § 2.2) é sempre a fonte da verdade.

;;; CODE:
(require 'cl-lib)
(require 'org)
(require 'tid/record)
(require 'tid/query)

(defcustom tid-export-org-file
  (expand-file-name "tid-export.org" user-emacs-directory)
  "Arquivo Org gerado por `tid-export-org', só para leitura/diff."
  :type 'file)

(defun tid-export-org (db &optional file)
  "Escreve todos os registros de DB como headings Org em FILE, para leitura/diff."

  (with-temp-file (or file tid-export-org-file)

    (org-mode)

    (insert "# -*- buffer-read-only: t; -*-\n")
    (insert "# gerado por tid-export-org — não é lido de volta, ver § 7.3\n\n")

    (dolist (record (tid-records db))

      (insert
       (format "* %s %s\n"
               (or (tid-title record) (tid-id record))
               (if (tid-tags record)
                   (format ":%s:" (mapconcat #'identity (tid-tags record) ":"))
                 "")))

      (dolist (prop
               (list
                (cons "TID_ID"      (tid-id record))
                (cons "TID_TYPE"    (tid-type record))
                (cons "ID"          (or (tid-roam-id record) ""))
                (cons "TID_PARENT"  (or (tid-parent-id record) ""))
                (cons "TID_FILE"    (or (tid-file record) ""))
                (cons "TID_DELETED" (if (tid-deleted-p record) "t" "nil"))))

        (insert (format "  :%s: %s\n" (car prop) (cdr prop)))))))

(provide 'tid/export-org)
;;; tid-export-org.el ends here
