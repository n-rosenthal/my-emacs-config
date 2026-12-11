;;; tid-integration.el --- Integração Emacs ↔ TID + armazenamento de conteúdo -*- lexical-binding: t; -*-

;;; Commentary:

;; Módulo de integração entre Emacs e o sistema TID (Temporal Identifier
;; Database) + armazenamento de conteúdo integral.
;;
;; O módulo inicia o processo Python `emacs_bridge.py` como subprocesso
;; (stdio JSON-RPC) e registra hooks do Emacs para:
;;
;;   1. `after-save-hook`        — ao salvar um arquivo .org, indexa o
;;                                 arquivo (TID records + write-back +
;;                                 conteúdo) no banco unificado.
;;   2. `find-file-hook`         — ao abrir um arquivo .org, garante que
;;                                 o TID do arquivo existe no banco.
;;   3. `org-insert-heading-hook`— ao criar uma nova headline, atribui um
;;                                 TID e escreve `:TID:` na propriedade.
;;   4. `kill-buffer-hook`       — ao fechar um buffer .org, indexa o
;;                                 conteúdo final.
;;
;; Comandos interativos:
;;
;;   M-x tid-index-buffer        Indexa o buffer atual.
;;   M-x tid-search              Busca por substring no conteúdo.
;;   M-x tid-show-stats          Mostra estatísticas do banco.
;;   M-x tid-get-by-tid          Mostra registro + conteúdo de um TID.
;;
;; Configuração:
;;
;;   (require 'tid-integration)
;;   (setq tid-bridge-python "/home/nrdc/org/roam/projects/vault/integration/.venv/bin/python")
;;   (setq tid-bridge-script "/home/nrdc/org/roam/projects/vault/integration/emacs_bridge.py")
;;   (tid-integration-mode 1)   ; ativa os hooks

;;; Code:

(require 'json)
(require 'subr-x)

(defgroup tid-integration nil
  "Integração Emacs ↔ TID + armazenamento de conteúdo."
  :group 'org)

(defcustom tid-bridge-python
  (or (executable-find "python3") "python3")
  "Executável Python usado para o processo bridge."
  :type 'string
  :group 'tid-integration)

(defcustom tid-bridge-script
  (expand-file-name "emacs_bridge.py"
                    (file-name-directory (or load-file-name buffer-file-name)))
  "Caminho do script Python `emacs_bridge.py`."
  :type 'string
  :group 'tid-integration)

(defcustom tid-org-extensions '(".org")
  "Extensões de arquivo que disparam a integração TID."
  :type '(repeat string)
  :group 'tid-integration)

(defcustom tid-index-on-save t
  "Indexa o arquivo ao salvar (after-save-hook)."
  :type 'boolean
  :group 'tid-integration)

(defcustom tid-index-on-find t
  "Garante o TID do arquivo ao abrir (find-file-hook)."
  :type 'boolean
  :group 'tid-integration)

(defcustom tid-index-on-kill t
  "Indexa o conteúdo final ao fechar o buffer (kill-buffer-hook)."
  :type 'boolean
  :group 'tid-integration)

(defcustom tid-assign-tid-on-heading t
  "Atribui TID a novas headlines (org-insert-heading-hook)."
  :type 'boolean
  :group 'tid-integration)

;; ---------------------------------------------------------------------
;; Processo bridge
;; ---------------------------------------------------------------------

(defvar tid-bridge-process nil
  "Processo do bridge Python (subprocesso stdio JSON-RPC).")

(defvar tid-bridge-queue nil
  "Fila de chamadas pendentes: ((callback . args) ...).")

(defvar tid-bridge-buffer "*tid-bridge*"
  "Buffer usado para o processo bridge.")

(defun tid-bridge-start ()
  "Inicia o processo bridge Python se ainda não estiver ativo."
  (unless (and tid-bridge-process
               (process-live-p tid-bridge-process))
    (setq tid-bridge-queue nil)
    (setq tid-bridge-process
          (make-process
           :name "tid-bridge"
           :buffer tid-bridge-buffer
           :command (list tid-bridge-python tid-bridge-script)
           :connection-type 'pipe
           :coding 'utf-8
           :noquery t
           :filter #'tid-bridge-filter
           :sentinel #'tid-bridge-sentinel))
    (message "TID bridge iniciado (pid %s)"
             (process-id tid-bridge-process))))

(defun tid-bridge-stop ()
  "Encerra o processo bridge."
  (when (and tid-bridge-process (process-live-p tid-bridge-process))
    (delete-process tid-bridge-process))
  (setq tid-bridge-process nil))

(defun tid-bridge-sentinel (process event)
  "Sentinel do processo bridge: reinicia se morrer inesperadamente."
  (when (memq (process-status process) '(exit signal))
    (setq tid-bridge-process nil)
    (when tid-bridge-queue
      (message "TID bridge encerrado com %d chamadas pendentes"
               (length tid-bridge-queue))
      (setq tid-bridge-queue nil))))

(defvar tid-bridge-pending-line nil
  "Acumula bytes parciais de uma linha JSON da resposta.")

(defun tid-bridge-filter (process output)
  "Filtro do processo bridge: processa linhas JSON completas."
  (setq tid-bridge-pending-line
        (concat tid-bridge-pending-line output))

  (while (string-match "\n" tid-bridge-pending-line)
    (let ((line (substring tid-bridge-pending-line 0 (match-beginning 0))))
      (setq tid-bridge-pending-line
            (substring tid-bridge-pending-line (match-end 0)))
      (tid-bridge-handle-response line))))

(defun tid-bridge-handle-response (line)
  "Processa uma linha JSON de resposta do bridge.

Usa `json-parse-string' (em vez de `json-read-from-string') pedindo
explicitamente hash-table para objetos e lista para arrays: o resto do
código (`tid-search', `tid-show-stats', `tid-get-by-tid') assume
`gethash' sobre a resposta e sobre qualquer objeto aninhado (ex.:
`result'), e `dolist' sobre arrays — o parser antigo devolvia alist
por padrão, o que quebrava ambos os casos com `wrong-type-argument
hash-table-p'."
  (let* ((data (ignore-errors
                 (json-parse-string line
                                     :object-type 'hash-table
                                     :array-type  'list
                                     :null-object nil
                                     :false-object nil)))
         (callback (pop tid-bridge-queue)))
    (when callback
      (funcall callback data))))

(defun tid-bridge-call (cmd args &optional callback)
  "Envia um comando JSON ao bridge.

CMD é o nome do comando (string), ARGS é um alist/plist de argumentos.
CALLBACK, se fornecido, é chamado com a resposta JSON (hash-table).
Se não fornecido, retorna a resposta de forma síncrona (bloqueante)."
  (tid-bridge-start)

  (let ((payload (json-encode
                  `((cmd . ,cmd)
                    (args . ,args)))))
    (if callback
        (progn
          (push callback tid-bridge-queue)
          (process-send-string tid-bridge-process (concat payload "\n")))
      ;;  Chamada síncrona: espera a resposta.
      (let ((response nil)
            (done nil))
        (push (lambda (data) (setq response data done t))
              tid-bridge-queue)
        (process-send-string tid-bridge-process (concat payload "\n"))
        (while (not done)
          (accept-process-output tid-bridge-process 0.1))
        response))))

;; ---------------------------------------------------------------------
;; Hooks
;; ---------------------------------------------------------------------

(defun tid-org-file-p ()
  "Retorna t se o buffer atual é um arquivo .org."
  (and buffer-file-name
       (let ((ext (file-name-extension buffer-file-name)))
         (and ext
              (member (concat "." ext) tid-org-extensions)))))

(defun tid-index-buffer (&optional callback)
  "Indexa o buffer atual (TID records + write-back + conteúdo)."
  (interactive)
  (when (and buffer-file-name (tid-org-file-p))
    (let ((path (expand-file-name buffer-file-name)))
      (tid-bridge-call "index-file" `((path . ,path)) callback))))

(defun tid-after-save ()
  "Hook after-save-hook: indexa o arquivo salvo."
  (when (and tid-index-on-save (tid-org-file-p))
    (tid-index-buffer)))

(defun tid-find-file ()
  "Hook find-file-hook: garante o TID do arquivo ao abrir."
  (when (and tid-index-on-find (tid-org-file-p))
    (tid-index-buffer)))

(defun tid-kill-buffer ()
  "Hook kill-buffer-hook: indexa o conteúdo final."
  (when (and tid-index-on-kill (tid-org-file-p))
    (tid-index-buffer)))

(defun tid-org-insert-heading ()
  "Hook org-insert-heading-hook: atribui TID a nova headline."
  (when (and tid-assign-tid-on-heading (tid-org-file-p))
    (tid-ensure-headline-tid)))

(defun tid-ensure-headline-tid ()
  "Garante que a headline atual tem :TID: na propriedade.

Se a headline não tiver :TID:, indexa o arquivo (o bridge atribui TIDs
e faz write-back), depois recarrega o buffer para refletir o :TID:."
  (let ((path (expand-file-name buffer-file-name)))
    (tid-bridge-call
     "index-file" `((path . ,path))
     (lambda (_resp)
       (when (and (buffer-live-p (current-buffer))
                  (not (eq (current-buffer) (window-buffer))))
         ;;  Recarrega o arquivo para ver o :TID: escrito pelo write-back
         (revert-buffer t t t))))))

;; ---------------------------------------------------------------------
;; Comandos interativos
;; ---------------------------------------------------------------------

(defun tid-search (query)
  "Busca QUERY no conteúdo armazenado e mostra resultados."
  (interactive "sBuscar: ")
  (tid-bridge-call
   "search" `((query . ,query) (limit . 50))
   (lambda (resp)
     (if (and resp (gethash "ok" resp))
         (let* ((results (gethash "result" resp))
                (buf (get-buffer-create "*tid-search*")))
           (with-current-buffer buf
             (erase-buffer)
             (dolist (r results)
               (let ((tid (gethash "tid" r))
                     (title (gethash "title" r)))
                 (insert (format "%s  %s\n" tid title))))
             (goto-char (point-min))
             (display-buffer buf)))
       (message "Busca falhou: %s" (and resp (gethash "error" resp)))))))

(defun tid-show-stats ()
  "Mostra estatísticas do banco unificado."
  (interactive)
  (tid-bridge-call
   "stats" nil
   (lambda (resp)
     (if (and resp (gethash "ok" resp))
         (let ((s (gethash "result" resp)))
           (message "TID: %s registros | %s documentos | %s headlines"
                    (gethash "records" s)
                    (gethash "documents" s)
                    (gethash "headlines" s)))
       (message "Stats falhou: %s" (and resp (gethash "error" resp)))))))

(defun tid-get-by-tid (tid)
  "Mostra o registro + conteúdo do TID."
  (interactive "sTID: ")
  (tid-bridge-call
   "get-by-tid" `((tid . ,tid))
   (lambda (resp)
     (if (and resp (gethash "ok" resp))
         (let ((result (gethash "result" resp)))
           (if result
               (message "TID %s: %s (%s) — %s"
                        (gethash "tid" result)
                        (gethash "kind" result)
                        (gethash "filepath" result)
                        (or (gethash "title" (gethash "content" result) "")
                            ""))
             (message "TID %s não encontrado" tid)))
       (message "Falha: %s" (and resp (gethash "error" resp)))))))

;; ---------------------------------------------------------------------
;; Modo global
;; ---------------------------------------------------------------------

;;;###autoload
(define-minor-mode tid-integration-mode
  "Ativa/desativa a integração Emacs ↔ TID."
  :global t
  :lighter " TID"
  (if tid-integration-mode
      (progn
        (add-hook 'after-save-hook #'tid-after-save)
        (add-hook 'find-file-hook #'tid-find-file)
        (add-hook 'kill-buffer-hook #'tid-kill-buffer)
        (add-hook 'org-insert-heading-hook #'tid-org-insert-heading)
        (tid-bridge-start))
    (remove-hook 'after-save-hook #'tid-after-save)
    (remove-hook 'find-file-hook #'tid-find-file)
    (remove-hook 'kill-buffer-hook #'tid-kill-buffer)
    (remove-hook 'org-insert-heading-hook #'tid-org-insert-heading)
    (tid-bridge-stop)))

(provide 'tid-integration)

;;; tid-integration.el ends here
