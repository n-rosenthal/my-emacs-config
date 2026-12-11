;;; activities/lib.el --- Funções utilitárias para atividades -*- lexical-binding: t; -*-
;;; Commentary:

;;; Code:
(require 'activities-types)
(require 'activities-config)
(require 'zid) ; para usar funções de zid (zid-now, zid-valid-p, etc.)

(defun activities-format-tags (tags)
  "Converte uma lista de strings TAGS para o formato org :tag1:tag2:.
Se TAGS for string, divide por espaços ou vírgulas."
  (cond
   ((stringp tags)
    (let ((tag-list (split-string tags "[ ,]+" t)))
      (if tag-list
          (concat ":" (mapconcat #'identity tag-list ":") ":")
        "")))
   ((listp tags)
    (if tags
        (concat ":" (mapconcat #'identity tags ":") ":")
      ""))
   (t "")))

(defun activities-parse-tags (tag-string)
  "Extrai uma lista de tags a partir de uma string no formato org :tag1:tag2:."
  (when (string-match-p ":" tag-string)
    (let ((clean (replace-regexp-in-string "\\`:+\\|:+\\'" "" tag-string)))
      (split-string clean ":" t))))

(defun activities-activity->row (act &optional columns)
  "Converte o objeto atividade ACT em uma lista de valores para a tabela org.
Usa COLUMNS (símbolos) ou `activities-columns'."
  (let ((cols (or columns activities-columns)))
    (mapcar
     (lambda (col)
       (pcase col
         ('zid (activity-zid act))
         ('inicio (activity-start act))
         ('fim (activity-end act))
         ('nome (activity-name act))
         ('descricao (activity-description act))
         ('tags (activities-format-tags (activity-tags act)))
         (_ "")))
     cols)))

(defun activities-row->string (act &optional columns)
  "Gera uma linha completa de tabela org para a atividade ACT."
  (let ((values (activities-activity->row act columns)))
    (concat "| " (mapconcat #'identity values " | ") " |")))

(defun activities-create-from-interactive ()
  "Cria uma nova atividade a partir de entrada interativa."
  (let* ((zid (or (and (fboundp 'zid-now) (zid-now))
                  (format-time-string "%Y%m%d%H%M")))
         (name (read-string "Nome da atividade: "))
         (start (read-string "Horário de início (ex. 08h30): "))
         (end (read-string "Horário de término: "))
         (desc (read-string "Descrição: "))
         (tags-input (read-string "Tags (separadas por espaço): "))
         (tags (if (string-empty-p tags-input)
                   activities-default-tags
                 (split-string tags-input "[ ,]+" t))))
    (make-activity :zid zid :start start :end end
                   :name name :description desc :tags tags)))

(provide 'activities-lib)
;;; activities-lib.el ends here
