;;; tid/cache.el --- memoização de consultas caras sobre o banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Invalida via tid-hooks.el (§9): qualquer create/update/delete/restore
;; limpa o cache inteiro.

;;; CODE:
(require 'cl-lib)
(require 'tid/hooks)

(defvar tid--cache (make-hash-table :test #'equal)
  "Tabela CHAVE -> resultado memoizado. CHAVE é (cons função-symbol args).")

(defun tid-cache-clear (&rest _)
  "Descarta todo o cache. Assinatura compatível com `tid-add-hook'."

  (clrhash tid--cache))

(defun tid-cache-setup ()
  "Registra a invalidação do cache nos eventos do banco (§9)."

  (dolist (event '(create update delete restore))
    (tid-add-hook event #'tid-cache-clear)))

(defmacro tid-cache-defun (name arglist &rest body)
  "Como `defun', mas memoiza o resultado em `tid--cache'."

  (declare (indent 2))

  (let ((key (gensym "tid-cache-key")))

    `(defun ,name ,arglist
       (let ((,key (list ',name ,@arglist)))
         (or (gethash ,key tid--cache)
             (puthash ,key (progn ,@body) tid--cache))))))

(tid-cache-defun tid-descendants-cached (db id)
  "Como `tid-descendants', mas memoizado."
  (tid-descendants db id))

(provide 'tid/cache)
;;; tid-cache.el ends here
