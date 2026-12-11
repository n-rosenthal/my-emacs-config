;;; tid/transaction.el --- agrupamento atômico de operações -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; A partir da migração para SQLite (ver Introdução), isto é uma casca
;; fina sobre sqlite-transaction/sqlite-commit/sqlite-rollback — não
;; mais snapshot + rollback manual em memória.

;;; CODE:
(require 'cl-lib)
(require 'sqlite)

(defmacro tid-with-transaction (db &rest body)
  "Executa BODY dentro de uma transação SQL em DB.

Se algum erro ocorrer em BODY, desfaz tudo (ROLLBACK) e repropaga o
erro; senão, confirma (COMMIT). DB é avaliado uma única vez — ao
contrário da versão anterior deste macro, não precisa mais ser um
*place* (não há mais nada para reatribuir via `setf', já que não
existe cópia em memória para trocar de volta)."

  (declare (indent 1))

  (let ((db-sym (gensym "tid-db")))

    `(let ((,db-sym ,db))

       (sqlite-transaction ,db-sym)

       (condition-case err

           (prog1 (progn ,@body)
             (sqlite-commit ,db-sym))

         (error
          (sqlite-rollback ,db-sym)
          (signal (car err) (cdr err)))))))

(provide 'tid/transaction)
;;; tid-transaction.el ends here
