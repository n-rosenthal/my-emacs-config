;;; projects/config.el --- constantes & funções auxiliares para o sistema de projectos -*- lexical-binding: t; -*-
;;; COMMENTARY:

;;; CODE:
(require 'org)

(declare-function org-roam-db-sync "org-roam" ())

;; Definição dos projetos e subprojetos correntes
(defvar my/projects
  '(("Sun in Scorpio")
    ("Aleph"
       "aleph-registers"
       "aleph-studies")
    ("Sun in Taurus")
    ("Ego")
    ("Vault"
       "vault-people")
    ("Lista de Leituras")
    ("Academia"
       "data-science"
       "computer-graphics-visualization"
       "programming-languages"
       "operating-systems"
       "linear-algebra"
       "concepts"))
  "Alist de projetos correntes.")

;; Retorna lista plana de todos os nomes para completion
(defun my/project-choices ()
  "Retorna lista plana de todos os nomes de projeto/subprojeto para completion."
  (let (choices)
    (dolist (entry my/projects)
      (let ((parent (car entry))
            (children (cdr entry)))
        (push parent choices)
        (dolist (child children)
          ;; exibido como "Pai > filho" para clareza de contexto
          (push (format "%s > %s" parent child) choices))))
    (nreverse choices)))

;; Converte a escolha de completion em uma tag org-roam
(defun my/project-choice-to-tag (choice)
  "Converte CHOICE (ex.: 'Aleph > aleph-registers') em string de tag."
  (if (string-match " > \\(.+\\)$" choice)
      (match-string 1 choice)   ; usa o nome do subprojeto como tag
    (downcase (replace-regexp-in-string " " "-" choice))))

(provide 'projects/config)
;;; projects/config.el ends here
