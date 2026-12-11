;;; ego-gdd.el --- Analytics + Dashboard -*- lexical-binding: t; -*-
;;; Commentary:
;;; módulo de configuração para o dashboard (v. =~/org/roam/general-dynamic-dashboard.org=)

;;; Code:
;; FIX: o `require` de ego-journal deve usar o load-path correto.
;; Garante que o diretório de módulos está no load-path antes do require.
(add-to-list 'load-path (expand-file-name "~/.emacs.d/modules/"))
(require 'org)
(require 'org-element)
(require 'org-table)
(require 'cl-lib)
(require 'subr-x)

;;;; SISTEMA para TAREFAS com org-agenda
;;;; @usage:
;;;;    #+BEGIN_SRC elisp :results raw
;;;;     (ego/org-dashboard-upcoming-deadlines 21)
;;;;    #+END_SRC
(defun ego/org-dashboard-upcoming-deadlines (&optional days)
  "Lista tarefas com DEADLINE nos próximos DAYS dias no buffer atual."
  (let* ((days (or days 21))
         (now (current-time))
         (limit (time-add now (days-to-time days)))
         (results '()))

    (org-map-entries
     (lambda ()
       (let* ((todo (org-get-todo-state))
              (deadline-str (org-entry-get (point) "DEADLINE")))
         (when (and todo deadline-str)
           (let ((ts (org-time-string-to-time deadline-str)))
             (when (and (time-less-p now ts)
                        (time-less-p ts limit))
               (push
                (list ts
                      (format "- [%s] %s (%s)\n"
                              todo
                              (org-get-heading t t t t)
                              (format-time-string "%Y-%m-%d" ts)))
                results))))))
     nil nil) ;; <- NÃO usa agenda, só o buffer atual

    ;; ordena por data real
    (setq results
          (sort results (lambda (a b)
                          (time-less-p (car a) (car b)))))

    (if results
        (concat "*** Próximos deadlines\n"
                (mapconcat #'cadr results ""))
      "*** Próximos deadlines\nNenhum deadline próximo.\n")))



;;;; CONFIG ─────────────────────────────────────────────────────────────

(defgroup ego/gdd nil "" :group 'org)

(defcustom ego/gdd-file "~/org/roam/gdd.org"
  "Caminho para o arquivo do General Dynamic Dashboard.")
(defcustom ego/journal-directory "~/org/roam/journal/"
  "Diretório dos arquivos de journal.")
(defcustom ego/gdd-days 30
  "Janela padrão de dias para análise.")

;;;; CACHE ──────────────────────────────────────────────────────────────

(defvar ego/gdd--cache (make-hash-table :test #'equal))

(defun ego/cache-get (file)
  "Retorna entrada cacheada para FILE ou computa e armazena."
  (or (gethash file ego/gdd--cache)
      (puthash file
               (list :acts  (ego/file-activities file)
                     :total (ego/file-total file))
               ego/gdd--cache)))

(defun ego/gdd-cache-clear ()
  "Limpa o cache de atividades."
  (interactive)
  (clrhash ego/gdd--cache))

;;;; TIME ───────────────────────────────────────────────────────────────

(defun ego/hhmm->min (s)
  "Converte string '9h05' em minutos (514). Retorna nil se não casar."
  (when (and s (string-match "\\([0-9]+\\)h\\([0-9][0-9]\\)" s))
    (+ (* 60 (string-to-number (match-string 1 s)))
       (string-to-number (match-string 2 s)))))

(defun ego/min->hhmm (m)
  "Converte minutos inteiros em string '9h05'."
  (format "%dh%02d" (/ m 60) (% m 60)))

;;;; CORE PARSING ───────────────────────────────────────────────────────

(defun ego/file-activities (file)
  "Retorna lista de alists de atividades do FILE org."
  (with-temp-buffer
    (insert-file-contents file)
    (org-mode)
    (let ((tbl (ego/find-activity-table)))
      (when tbl
        (goto-char (org-element-property :begin tbl))
        (let* ((data    (org-table-to-lisp))
               ;; A primeira linha pode ser a de cabeçalho; pula hlines
               (rows    (seq-filter (lambda (r) (not (eq r 'hline))) data))
               (headers (mapcar #'intern (car rows)))
               (entries (cdr rows)))
          (mapcar (lambda (row)
                    (cl-pairlis headers row))
                  entries))))))

(defun ego/file-total (file)
  "Retorna o total de minutos registrados em FILE."
  (cl-reduce
   #'+
   (mapcar (lambda (a)
             (let ((s (ego/hhmm->min (alist-get 'inicio a)))
                   (e (ego/hhmm->min (alist-get 'fim    a))))
               (if (and s e (> e s)) (- e s) 0)))
           (ego/file-activities file))
   :initial-value 0))

;;;; FILE LIST ──────────────────────────────────────────────────────────

(defun ego/journal-files ()
  "Lista todos os arquivos de journal com nome no formato YYYY-MM-DD.org."
  (directory-files ego/journal-directory t "^[0-9].*\\.org$"))

;;;; ANALYTICS ──────────────────────────────────────────────────────────

(defun ego/aggregate-by-tag (files)
  "Agrega duração total (minutos) por tag em FILES. Retorna hash-table."
  (let ((table (make-hash-table :test #'equal)))
    (dolist (f files)
      (dolist (a (ego/file-activities f))
        (let ((tags (split-string (or (alist-get 'tags a) "") "," t "[ \t]+")))
          (dolist (tag tags)
            (let* ((s   (ego/hhmm->min (alist-get 'inicio a)))
                   (e   (ego/hhmm->min (alist-get 'fim    a)))
                   (dur (if (and s e (> e s)) (- e s) 0)))
              (puthash tag (+ dur (gethash tag table 0)) table))))))
    table))

;;;; SCORE ──────────────────────────────────────────────────────────────

(defun ego/score-day (file)
  "Calcula score de produtividade [0..100] para FILE."
  (let* ((acts  (ego/file-activities file))
         (total (ego/file-total file))
         (goal  (* 60 6))                   ; meta: 6h
         (eff   (min 1.0 (/ (float total) goal)))
         (n     (length acts))
         (frag  (if (> n 0) (/ 1.0 (sqrt n)) 0))
         (avg   (if (> n 0) (/ total n) 0))
         (focus (/ (float avg) 120.0)))     ; normaliza ~2h de avg
    (* 100.0 eff frag focus)))

(defun ego/score-range (files)
  "Média do score de produtividade para FILES."
  (let ((scores (mapcar #'ego/score-day files)))
    (/ (apply #'+ scores) (max 1 (length scores)))))

;;;; SERIES ─────────────────────────────────────────────────────────────

(defun ego/gdd--daily-series (n)
  "Retorna lista de (date total-min) dos últimos N dias."
  (cl-loop for i from (1- n) downto 0
           for time = (time-subtract (current-time) (days-to-time i))
           for date = (format-time-string "%Y-%m-%d" time)
           for file = (expand-file-name (concat date ".org")
                                        ego/journal-directory)
           collect (list date
                         (if (file-exists-p file)
                             (ego/file-total file)
                           0))))

(defun ego/gdd-score-series (n)
  "Retorna lista de (date score) dos últimos N dias."
  (cl-loop for i from (1- n) downto 0
           for time = (time-subtract (current-time) (days-to-time i))
           for date = (format-time-string "%Y-%m-%d" time)
           for file = (expand-file-name (concat date ".org")
                                        ego/journal-directory)
           collect (list date
                         (if (file-exists-p file)
                             (ego/score-day file)
                           0))))

;;;; GENERATORS ─────────────────────────────────────────────────────────

(defun ego/gdd--gen-hoje ()
  "Gera string org para o bloco EGO_HOJE."
  (let* ((date (format-time-string "%Y-%m-%d"))
         (file (expand-file-name (concat date ".org") ego/journal-directory)))
    (if (not (file-exists-p file))
        "/nenhum registro hoje/\n"
      (let* ((acts  (ego/file-activities file))
             (total (ego/file-total file)))
        (concat (format "Total: *%s*\n\n" (ego/min->hhmm total))
                (if acts
                    (mapconcat
                     (lambda (a)
                       (format "- [%s→%s] %s :: %s\n"
                               (or (alist-get 'inicio a) "?")
                               (or (alist-get 'fim     a) "?")
                               (or (alist-get 'atividade a) "")
                               (or (alist-get 'descricao  a) "")))
                     acts "")
                  "/nenhuma atividade registrada/\n"))))))

(defun ego/gdd--gen-semana ()
  "Gera string org para o bloco EGO_SEMANA."
  (let ((files (last (sort (ego/journal-files) #'string<) 7)))
    (if (null files)
        "/sem dados na semana/\n"
      (mapconcat
       (lambda (f)
         (format "- %s → *%s*\n"
                 (file-name-base f)
                 (ego/min->hhmm (ego/file-total f))))
       files ""))))

(defun ego/gdd--gen-passado ()
  "Gera string org para o bloco EGO_PASSADO (últimos 30 dias)."
  (let* ((series (ego/gdd--daily-series ego/gdd-days))
         (total  (apply #'+ (mapcar #'cadr series)))
         (media  (/ total (max 1 ego/gdd-days))))
    (format "Média diária (últimos %d dias): *%s*\nTotal acumulado: *%s*\n"
            ego/gdd-days
            (ego/min->hhmm media)
            (ego/min->hhmm total))))

(defun ego/gdd--gen-plot-tempo ()
  "Gera tabela org + diretiva PLOT para o bloco EGO_PLOT_TEMPO."
  (let ((data (ego/gdd--daily-series 14)))
    (concat
     "| date | hours |\n|------+-------|\n"
     (mapconcat
      (lambda (d)
        (format "| %s | %.2f |" (car d) (/ (cadr d) 60.0)))
      data "\n")
     "\n\n#+PLOT: title:\"Tempo diário\" ind:1 type:2d with:lines\n")))

(defun ego/gdd--gen-plot-score ()
  "Gera tabela org + diretiva PLOT para o bloco EGO_PLOT_SCORE."
  (let ((data (ego/gdd-score-series 14)))
    (concat
     "| date | score |\n|------+-------|\n"
     (mapconcat
      (lambda (d)
        (format "| %s | %.2f |" (car d) (cadr d)))
      data "\n")
     "\n\n#+PLOT: title:\"Score de Produtividade\" ind:1 type:2d with:lines\n")))

;;;; BLOCK ENGINE ───────────────────────────────────────────────────────

(defun ego/replace-block (name content)
  "Substitui o conteúdo interno do bloco #+BEGIN_NAME ... #+END_NAME por CONTENT."
  (let ((beg-re (concat "^#\\+BEGIN_" (regexp-quote name) "\\b"))
        (end-re (concat "^#\\+END_"   (regexp-quote name) "\\b")))
    (save-excursion
      (goto-char (point-min))
      (when (re-search-forward beg-re nil t)
        (forward-line 1)
        (let ((start (point)))
          (unless (re-search-forward end-re nil t)
            (error "Bloco #+END_%s não encontrado" name))
          (beginning-of-line)
          (delete-region start (point))
          (insert content))))))

;;;; MAIN UPDATE ────────────────────────────────────────────────────────

;; FIX: o dolist original estava com o body vazio e o save-buffer fora
;; do dolist. Além disso, as funções referenciadas (my/gdd--gen-*) não
;; existem — substituídas pelas funções ego/* definidas neste arquivo.
(defun ego/gdd-update ()
  "Atualiza todos os blocos dinâmicos do dashboard GDD."
  (interactive)
  (ego/gdd-cache-clear)
  (with-current-buffer (find-file-noselect ego/gdd-file)
    (dolist (pair '(("EGO_HOJE"       . ego/gdd--gen-hoje)
                    ("EGO_SEMANA"     . ego/gdd--gen-semana)
                    ("EGO_PASSADO"    . ego/gdd--gen-passado)
                    ("EGO_PLOT_TEMPO" . ego/gdd--gen-plot-tempo)
                    ("EGO_PLOT_SCORE" . ego/gdd--gen-plot-score)))
      (condition-case err
          (ego/replace-block (car pair)
                             (funcall (cdr pair)))
        (error (message "ego/gdd-update: erro no bloco %s: %s"
                        (car pair) err))))
    (save-buffer)
    (message "Dashboard GDD atualizado.")))

;;;; INTERACTIVE INSERTS ────────────────────────────────────────────────

(defun ego/gdd-insert-plot ()
  "Insere tabela de tempo diário (14 dias) e chama org-plot/gnuplot."
  (interactive)
  (let ((data (ego/gdd--daily-series 14)))
    (insert "| date | hours |\n|------+-------|\n")
    (dolist (d data)
      (insert (format "| %s | %.2f |\n" (car d) (/ (cadr d) 60.0))))
    (insert "\n#+PLOT: title:\"Produtividade diária\" ind:1 type:2d with:lines\n")
    (org-plot/gnuplot)))

(defun ego/gdd-insert-score-plot ()
  "Insere tabela de score diário (14 dias) e chama org-plot/gnuplot."
  (interactive)
  (let ((data (ego/gdd-score-series 14)))
    (insert "| date | score |\n|------+-------|\n")
    (dolist (d data)
      (insert (format "| %s | %.2f |\n" (car d) (cadr d))))
    (insert "\n#+PLOT: title:\"Score de Produtividade\" ind:1 type:2d with:lines\n")
    (org-plot/gnuplot)))

;;;; KEYBINDING ─────────────────────────────────────────────────────────

;; C-c e u  →  atualizar o dashboard GDD (update)
;; Nota: C-c e g (abrir o gdd.org) está definido em ego-journal.el
(global-set-key (kbd "C-c e u") #'ego/gdd-update)

(provide 'ego-gdd)
;;; ego-gdd.el ends here
