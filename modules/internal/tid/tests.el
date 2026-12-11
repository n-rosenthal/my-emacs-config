;;; tests.el --- testes ERT para o sistema TID -*- lexical-binding: t; -*-
;;; COMMENTARY:

;;; CODE:
(require 'ert)
(require 'tid)

(defmacro tid-test-with-db (db-var &rest body)
  "Liga DB-VAR a um banco tid efêmero (:memory:) durante BODY."
  (declare (indent 1))
  `(let ((,db-var (tid-db-open ":memory:")))
     (unwind-protect
         (progn ,@body)
       (tid-db-close ,db-var))))

(ert-deftest tid-test-create-and-find ()
  (tid-test-with-db db
    (let ((r (tid-create db "Project" "roam-uuid-1")))
      (tid-db-insert db r)
      (should (tid-find db (tid-id r)))
      (should (equal (tid-find-roam-id db "roam-uuid-1") r)))))

(ert-deftest tid-test-parent-child ()
  (tid-test-with-db db
    (let* ((proj (tid-db-insert db (tid-create db "Project" nil)))
           (task (tid-db-insert db (tid-create db "Task" nil :parent-id (tid-id proj)))))
      (should (member task (tid-find-parent db (tid-id proj))))
      (should (equal (tid-parent-id task) (tid-id proj))))))

(ert-deftest tid-test-tags ()
  (tid-test-with-db db
    (let ((r (tid-db-insert
              db
              (tid-create db "Task" nil :tags '("urgente" "casa")))))
      (should (equal (tid-tags (tid-find db (tid-id r))) '("casa" "urgente")))
      (should (member r (tid-find-tag db "urgente"))))))

(ert-deftest tid-test-soft-delete ()
  (tid-test-with-db db
    (let ((r (tid-db-insert db (tid-create db "Task" nil))))
      (tid-delete db (tid-id r))
      (should (tid-db-deleted-p db (tid-id r)))
      (tid-restore db (tid-id r))
      (should-not (tid-db-deleted-p db (tid-id r))))))

(ert-deftest tid-test-duplicate-tid-error ()
  (tid-test-with-db db
    (let ((r (tid-create db "Task" nil)))
      (tid-db-insert db r)
      (should-error (tid-db-insert db r)))))

(ert-deftest tid-test-duplicate-roam-id-error ()
  (tid-test-with-db db
    (tid-db-insert db (tid-create db "Note" "same-uuid"))
    (should-error
     (tid-db-insert db (tid-create db "Note" "same-uuid")))))

(ert-deftest tid-test-composite-index ()
  (tid-test-with-db db
    (let* ((proj (tid-db-insert db (tid-create db "Project" nil)))
           (task1 (tid-db-insert db (tid-create db "Task" nil :parent-id (tid-id proj))))
           (task2 (tid-db-insert db (tid-create db "Task" nil :parent-id (tid-id proj))))
           (person (tid-db-insert db (tid-create db "Person" nil :parent-id (tid-id proj)))))
      (should (= 2 (length (tid-find-type-and-parent db "Task" (tid-id proj)))))
      (should-not (member person (tid-find-type-and-parent db "Task" (tid-id proj)))))))

(ert-deftest tid-test-update-reindexes ()
  (tid-test-with-db db
    (let* ((proj (tid-db-insert db (tid-create db "Project" nil)))
           (task (tid-db-insert db (tid-create db "Task" nil :parent-id (tid-id proj)))))
      (tid-update db (tid-id task) :type "Subtask")
      (should-not (member task (tid-find-type-and-parent db "Task" (tid-id proj))))
      (should (member
               (tid-find db (tid-id task))
               (tid-find-type-and-parent db "Subtask" (tid-id proj)))))))

(ert-deftest tid-test-graph-descendants-and-ancestors ()
  (tid-test-with-db db
    (let* ((root (tid-db-insert db (tid-create db "Project" nil)))
           (child (tid-db-insert db (tid-create db "Task" nil :parent-id (tid-id root))))
           (grandchild (tid-db-insert db (tid-create db "Subtask" nil :parent-id (tid-id child)))))
      (should (member grandchild (tid-descendants db (tid-id root))))
      (should (member root (tid-ancestors db (tid-id grandchild))))
      (should (equal (sort (tid-descendant-ids db (tid-id root)) #'string<)
                      (sort (mapcar #'tid-id (list child grandchild)) #'string<)))
      (should (tid-root-p db (tid-id root)))
      (should-not (tid-root-p db (tid-id child))))))

(ert-deftest tid-test-transaction-rollback ()
  (tid-test-with-db db
    (should-error
     (tid-with-transaction db
       (tid-db-insert db (tid-create db "Task" nil))
       (error "forçando rollback")))
    (should (= 0 (length (tid-find-type db "Task"))))))

(ert-deftest tid-test-transaction-commit ()
  (tid-test-with-db db
    (tid-with-transaction db
      (tid-db-insert db (tid-create db "Task" nil))
      (tid-db-insert db (tid-create db "Task" nil)))
    (should (= 2 (length (tid-find-type db "Task"))))))

(ert-deftest tid-test-purge-cascades-tags ()
  (tid-test-with-db db
    (let ((r (tid-db-insert db (tid-create db "Task" nil :tags '("x")))))
      (tid-purge db (tid-id r))
      (should-not (tid-find db (tid-id r)))
      (should-not (tid-find-tag db "x")))))

(provide 'tid/tests)
;;; tests.el ends here
