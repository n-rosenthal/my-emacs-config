;;; tid/hooks.el --- sistema de eventos do banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Eventos suportados: 'create, 'update, 'delete, 'restore.

;;; CODE:
(require 'cl-lib)

(defvar tid--hooks (make-hash-table :test #'eq)
  "Tabela EVENTO -> lista de funções (record) a chamar.")

(defun tid-add-hook (event fn)
  "Registra FN para ser chamada quando EVENT ocorrer.

EVENT é um símbolo: 'create, 'update, 'delete ou 'restore.
FN recebe o registro afetado como único argumento."

  (puthash event
           (cons fn (gethash event tid--hooks))
           tid--hooks))

(defun tid-remove-hook (event fn)
  "Remove FN da lista de callbacks de EVENT."

  (puthash event
           (remove fn (gethash event tid--hooks))
           tid--hooks))

(defun tid-run-hook (event record)
  "Executa todos os callbacks registrados para EVENT, passando RECORD."

  (dolist (fn (gethash event tid--hooks))
    (funcall fn record)))

(provide 'tid/hooks)
;;; tid-hooks.el ends here
