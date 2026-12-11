;;; activities-engine.el --- Comandos e integração com journal -*- lexical-binding: t; -*-
;;; Commentary:

;;; Code:
(require 'activities-lib)
(require 'activities-config)
(require 'zid) ; para registro de atividades como zid-record
(require 'org)
(require 'org-table)

;; Variáveis que devem ser fornecidas pelo módulo journal/config
;; Se não existirem, definimos valores padrão.
(defvar ego/section-activities "Atividades"
  "Nome da headline que contém a tabela de atividades.")
(defvar ego/journal-open nil
  "Função para abrir o journal do dia. Se não definida, usa find-file.")
(defvar ego/zid nil
  "Função que retorna o zid atual para o journal.")
(defvar ego/activity-columns '(zid inicio fim nome descricao tags))

;; Funções auxiliares para encontrar a tabela (adaptadas do journal/activities.el)
(defun activities-find-table ()
  "Retorna o elemento `table' dentro da seção de atividades, ou nil."
  (let ((ast (org-element-parse-buffer)))
    (org-element-map ast 'headline
      (lambda (hl)
        (when (string= (org-element-property :raw-value hl)
                       (or ego/section-activities activities-table-name))
          (org-element-map hl 'table #'identity nil t)))
      nil t)))

(defun activities-goto-table ()
  "Move o ponto para o início da tabela de atividades.
Sinaliza erro se a tabela não for encontrada."
  (let ((tbl (activities-find-table)))
    (unless tbl (error "Tabela de atividades não encontrada"))
    (goto-char (org-element-property :begin tbl))))

;;; Adicionar atividade ao journal atual
(defun activities-add-to-journal (activity)
  "Adiciona uma linha na tabela de atividades do journal aberto com os dados de ACTIVITY."
  (save-excursion
    (activities-goto-table)
    (goto-char (org-table-end))
    (forward-line -1)
    (end-of-line)
    (insert "\n" (activities-row->string activity ego/activity-columns))
    (org-table-align)))

;;; Registro no sistema ZID
(defun activities-register-as-zid (activity)
  "Registra a atividade como um registro-zid, se o sistema zid estiver disponível."
  (when (and (fboundp 'zid-create-record)
             (fboundp 'zid-global-trie))
    (let* ((desc (format "%s (%s - %s)" (activity-name activity)
                         (activity-start activity) (activity-end activity)))
           (ref (format "org-journal:%s" (activity-zid activity))))
      ;; Tenta usar a função de criação do zid, se existir
      (condition-case nil
          (zid-create-record "ActivityType" 0 desc ref)
        (error (message "activities: falha ao registrar zid para %s" (activity-zid activity)))))))

;;; Comando principal
(defun activities-new-activity ()
  "Cria uma nova atividade interativamente, registra no zid e adiciona ao journal atual."
  (interactive)
  (let ((act (activities-create-from-interactive)))
    ;; Registra no sistema ZID
    (activities-register-as-zid act)
    ;; Adiciona ao journal
    (if (fboundp 'ego/journal-open)
        (funcall 'ego/journal-open)
      (error "Função ego/journal-open não definida. Defina-a para abrir o journal correto."))
    (activities-add-to-journal act)
    (save-buffer)
    (message "Atividade adicionada: %s" (activity-name act))))

;;; Comando para listar atividades recentes (opcional)
(defun activities-list-recent (&optional n)
  "Lista as últimas N atividades (padrão 10) usando o sistema zid."
  (interactive "p")
  (when (and (fboundp 'zid-trie-list) (boundp 'zid-global-trie))
    (let* ((all (zid-trie-list zid-global-trie))
           (filtered (cl-remove-if-not (lambda (r) (string= (zid-record-type r) "ActivityType")) all))
           (sorted (sort filtered (lambda (a b) (string> (zid-record-zid a) (zid-record-zid b)))))
           (recent (cl-subseq sorted 0 (min n (length sorted)))))
      (if recent
          (with-output-to-temp-buffer "*Atividades Recentes*"
            (princ "Últimas atividades registradas:\n\n")
            (dolist (rec recent)
              (princ (format "%s | %s\n" (zid-record-zid rec) (zid-record-descricao rec)))))
        (message "Nenhuma atividade encontrada.")))))

(provide 'activities-engine)
;;; activities-engine.el ends here
