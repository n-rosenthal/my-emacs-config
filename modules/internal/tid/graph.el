;;; tid/graph.el --- relações pai/filhos/grafo sobre o banco tid -*- lexical-binding: t; -*-
;;; COMMENTARY:

;; Construído sobre tid-query.el (SQL); não escreve SQL "de grafo"
;; diretamente, exceto na variante documentada em § 8.1.

;;; CODE:
(require 'cl-lib)
(require 'tid/query)

(defun tid-descendants (db id)
  "Retorna todos os descendentes (filhos, netos, ...) de ID, em pré-ordem."

  (let (result)

    (dolist (child (tid-find-parent db id))

      (push child result)

      (setq result
            (append (nreverse (tid-descendants db (tid-id child)))
                    result)))

    (nreverse result)))

(defun tid-ancestors (db id)
  "Retorna todos os ancestrais de ID, do pai imediato até a raiz."

  (let (result
        (current (tid-find db id)))

    (while (and current (tid-parent-id current))

      (setq current (tid-find db (tid-parent-id current)))

      (when current
        (push current result)))

    (nreverse result)))

(defun tid-root-p (db id)
  "Retorna t caso ID não tenha pai (é raiz de sua árvore)."

  (let ((record (tid-find db id)))

    (and record (null (tid-parent-id record)))))

(defun tid-descendant-ids (db id)
  "Como `tid-descendants', mas retorna só os TIDs, via CTE recursiva."

  (mapcar
   #'car
   (sqlite-select
    db
    "WITH RECURSIVE subtree(id) AS (
       SELECT id FROM tid_records WHERE parent_id = ?
       UNION ALL
       SELECT r.id FROM tid_records r
       JOIN subtree s ON r.parent_id = s.id
     )
     SELECT id FROM subtree"
    (list id))))

(provide 'tid/graph)
;;; tid-graph.el ends here
