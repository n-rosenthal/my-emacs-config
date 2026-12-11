;;; tid/storage.el --- persistência de registros do banco de dados tid -*- lexical-binding: t; -*-
;;; COMMENTARY:


;;; CODE:
(require 'cl-lib)

(defcustom tid-storage-file
  (expand-file-name
   "tid-database.el"
   user-emacs-directory)
  "Arquivo utilizado para persistir o banco TID."
  :type 'file)

(defun tid-save (db &optional file)
  "Salva DB em FILE."

  (with-temp-file (or file tid-storage-file)

    (let ((print-length nil)
          (print-level nil))

      (prin1 db (current-buffer)))))

(defun tid-load (&optional file)
  "Carrega um banco previamente salvo."

  (with-temp-buffer

    (insert-file-contents
     (or file tid-storage-file))

    (read (current-buffer))))

(provide 'tid/storage)
;;; tid-storage.el ends here
