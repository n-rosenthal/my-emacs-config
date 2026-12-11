;;; projects/readings.el --- Lista de leituras e referências -*- lexical-binding: t; -*-

;;; Code:
(require 'org)
(require 'org-element)
(require 'projects/config)  ; para my/zettelkasten-id

(defvar my/reading-list-file
  (expand-file-name "projects/lista-de-leituras.org" "~/org/roam/")
  "Arquivo onde fica a lista de leituras.")

(defvar my/reading-list-heading "Índice de Leituras"
  "Heading principal da lista de leituras.")

;; Formata a string de autores no estilo "Sobrenome, Nome"
(defun my/reading-list--format-authors (authors-string)
  "Converte uma string de autores em formatos de exibição e lista.
Autores separados por ';'. Cada autor pode estar em ordem direta
('Nome Sobrenome') ou invertida ('Sobrenome, Nome').
Retorna cons (display . lista) onde:
  display → '/Sobrenome/, Nome; /Sobrenome2/, Nome2'  (org itálico)
  lista   → '[Sobrenome, Nome; Sobrenome2, Nome2]'"
  (let* ((authors (mapcar #'string-trim
                          (split-string authors-string ";" t "[ \t\n]+")))
         (normalized
          (mapcar (lambda (a)
                    (if (string-match "^\\([^,]+\\),[ \t]*\\(.+\\)$" a)
                        (cons (string-trim (match-string 1 a))
                              (string-trim (match-string 2 a)))
                      (let ((parts (split-string a " " t)))
                        (if (> (length parts) 1)
                            (cons (car (last parts))
                                  (string-join (butlast parts) " "))
                          (cons a "")))))
                  authors))
         (fmt-display
          (mapconcat (lambda (n)
                       (if (string-empty-p (cdr n))
                           (car n)
                         (format "/%s/, %s" (car n) (cdr n))))
                     normalized "; "))
         (fmt-list
          (format "[%s]"
                  (mapconcat (lambda (n)
                               (if (string-empty-p (cdr n))
                                   (car n)
                                 (format "%s, %s" (car n) (cdr n))))
                             normalized "; "))))
    (cons fmt-display fmt-list)))

;; Monta o heading da entrada de leitura
(defun my/reading-list--make-heading (title authors-display edition year)
  "Constrói o heading org com TITLE, AUTHORS-DISPLAY, EDITION e YEAR."
  (format "%s%s%s"
          title
          (if (string-empty-p authors-display) ""
            (format ", %s" authors-display))
          (if (string-empty-p edition) ""
            (format ". %s. Ed. (%s)" edition year))))

;; Adiciona nova entrada à lista de leituras interativamente
(defun my/add-reading ()
  "Adiciona interativamente uma nova entrada à lista de leituras."
  (interactive)
  (let* ((title    (read-string "Título: "))
         (authors  (read-string "Autores (separados por ';'): "))
         (year     (read-string "Ano: "))
         (edition  (read-string "Edição (deixe em branco se N/A): "))
         (tpages   (read-string "Total de páginas: "))
         (authors-fmt  (my/reading-list--format-authors authors))
         (authors-disp (car authors-fmt))
         (authors-list (cdr authors-fmt))
         (heading-text (my/reading-list--make-heading title authors-disp edition year))
         (zid          (my/zettelkasten-id))
         (cdate        (format-time-string "%Y-%m-%d"))
         (uid          (org-id-new))
         (entry (format
                 "** %s
:PROPERTIES:
:ID:       %s
:DOCTYPE:  reading-note
:ZID:      %s
:CDATE:    %s
:TITLE:    %s
:AUTHOR:   %s
:YEAR:     %s
:TPAGES:   %s
:END:
[status: QUEUE] [last-read: f] [pages-read: f] [progress: f]
*** referências
-
"
                 heading-text uid zid cdate title authors-list year tpages)))
    (with-current-buffer (find-file-noselect my/reading-list-file)
      (org-with-wide-buffer
       (goto-char (point-min))
       (let ((found (re-search-forward
                     (format "^\\*+[ \t]+%s[ \t]*$"
                             (regexp-quote my/reading-list-heading))
                     nil t)))
         (unless found
           (error "Heading '%s' não encontrado em %s"
                  my/reading-list-heading my/reading-list-file))
         (org-end-of-subtree t t)
         (forward-line -1)
         (end-of-line)
         (insert "\n" entry)))
      (save-buffer))
    (org-roam-db-sync)
    (message "✓ '%s' adicionado à lista de leituras." title)))

;; Atalho: adicionar leitura
(global-set-key (kbd "C-c r l") #'my/add-reading)

(provide 'projects/readings)
;; project/readings.el ends here
