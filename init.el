;;; init.el --- Entry point -*- lexical-binding: t; -*-
;;; Commentary:

;;; Code:

;; 1. OPTIMIZATION: Performance tweaks for startup
(setq gc-cons-threshold (* 50 1000 1000))
(add-hook 'emacs-startup-hook
          (lambda () (setq gc-cons-threshold (* 2 1000 1000))))

;; 2. PACKAGE MANAGER: Bootstrap Elpaca first
(defvar elpaca-installer-version 0.12) ; Updated to match current spec
(defvar elpaca-directory (expand-file-name "elpaca/" user-emacs-directory))
(defvar elpaca-builds-directory (expand-file-name "builds/" elpaca-directory))
(defvar elpaca-repos-directory (expand-file-name "repos/" elpaca-directory))
(defvar elpaca-order '(elpaca :repo "https://github.com/progfolio/elpaca.git"
                              :ref nil :depth 1
                              :files (:defaults "elpaca-test.el")
                              :build (:not elpaca--activate-package)))
(let* ((repo  (expand-file-name "elpaca/" elpaca-repos-directory))
       (build (expand-file-name "builds/elpaca/" elpaca-directory)) ; Fixed path resolution
       (order (cdr elpaca-order))
       (default-directory repo))
  (add-to-list 'load-path (if (file-exists-p build) build repo))
  (unless (file-exists-p repo)
    (make-directory repo t)
    (when (< emacs-major-version 28) (require 'subr-x))
    (condition-case-unless-debug err
        (if-let* ((buffer (pop-to-buffer-same-window "*elpaca-bootstrap*"))
                  ((zerop (apply #'call-process
                                 `("git" nil ,buffer t "clone"
                                   ,@(when-let* ((depth (plist-get order :depth)))
                                       (list (format "--depth=%d" depth)
                                             "--no-single-branch"))
                                   ,(plist-get order :repo) ,repo))))
                  ((zerop (call-process "git" nil buffer t "checkout"
                                        (or (plist-get order :ref) "--"))))
                  (emacs (concat invocation-directory invocation-name))
                  ((zerop (call-process emacs nil buffer nil "-Q" "-L" "." "--batch"
                                        "--eval" "(byte-recompile-directory \".\" 0 'force)")))
                  ((require 'elpaca))
                  ((elpaca-generate-autoloads "elpaca" repo)))
            (progn (message "%s" (buffer-string)) (kill-buffer buffer))
          (error "%s" (with-current-buffer buffer (buffer-string))))
      ((error) (warn "%s" err) (delete-directory repo 'recursive))))
  (unless (require 'elpaca-autoloads nil t)
    (require 'elpaca)
    (elpaca-generate-autoloads "elpaca" repo)
    (load "./elpaca-autoloads")))
(add-hook 'after-init-hook #'elpaca-process-queues)
(elpaca `(,@elpaca-order))

;; Initialize use-package integration for Elpaca
(elpaca elpaca-use-package
  (elpaca-use-package-mode))
(setq use-package-always-ensure t)

;; Block until Elpaca is ready before defining packages
(elpaca-wait)

;; 3. PACKAGES: Download and configure packages safely via Elpaca
(use-package magit
  :ensure t)

(use-package transient
  :ensure t)

(use-package exec-path-from-shell
  :ensure t
  :config (exec-path-from-shell-initialize))

;; 4. PATH EXTRACTION: Configure paths for custom modules
;; ONLY include the top level root modules folder. Do NOT sub-target journal or projects here.
(add-to-list 'load-path (expand-file-name "modules/" user-emacs-directory))

;; ESS (Emacs Speaks Statistics)
(add-to-list 'load-path "~/.emacs.d/ess/ess-26.01.0/lisp")
(load "ess-autoloads")
(require 'ess-r-mode)

;; 5. CUSTOM SCRIPTS: Your Git Auto-Save Functions
(defvar magit-directories-to-save
  '(
    "~/org/"
    "~/.emacs.d/"
   )
  "Lista de diretórios para serem salvos em git.")

(defun my-magit-commit-projects-dir ()
  "Automatically save, stage, and commit all changes inside `magit-directories-to-save'."
  (interactive)
  (let ((buffers (buffer-list)))
    (dolist (buf buffers)
      (with-current-buffer buf
        (when (and buffer-file-name (stringp buffer-file-name))
          (let ((expanded-file (expand-file-name buffer-file-name)))
            (dolist (dir magit-directories-to-save)
              (when (string-prefix-p (expand-file-name dir) expanded-file)
                (save-buffer))))))))

  (dolist (dir magit-directories-to-save)
    (let ((default-directory (expand-file-name dir)))
      (if (and (file-directory-p default-directory)
               (magit-inside-git-dir-p))
          (progn
            (magit-stage-modified t)
            (magit-call-git "commit" "-m" (format "Auto-commit: %s" (current-time-string)))
            (message "Successfully committed repository: %s" dir))
        (message "Skipped: %s is not a valid Git repository" dir)))))

(global-set-key (kbd "C-c C-x c") #'my-magit-commit-projects-dir)

(use-package rust-mode
  :ensure t)

(use-package ob-rust
  :ensure t
  :after org)

(setenv "PATH" (concat (expand-file-name "~/.cargo/bin") ":" (getenv "PATH")))
(add-to-list 'exec-path (expand-file-name "~/.cargo/bin"))

;; 6. MODULE INITIALIZATION: Load custom modules
(require 'my-ui)                      
(require 'my-keybindings)
(require 'my-org)
(require 'my-completion)    
(require 'my-help)          
(require 'my-coding)        
(require 'my-misc)          
(require 'my-definitions)   

;; publicação & imagem digital
(setq nr/vault "~/study-vault/")
(add-to-list 'load-path "~/study-vault/project-code/publishing/lisp")
(require 'nr)

(setq org-plot/gnuplot-program "gnuplot")
(setq native-comp-async-report-warnings-errors 'silent)

;; 7. SYSTEM CONFIG: Sane Defaults & Framework UI Hooks
(when (eq system-type 'gnu/linux)
  (setq x-super-keysym 'meta))

(add-to-list 'default-frame-alist '(fullscreen . maximized))

(setq-default
  indent-tabs-mode nil
  tab-width 4
  fill-column 80)
(setq
  require-final-newline t
  sentence-end-double-space nil
  delete-by-moving-to-trash t)

(global-auto-revert-mode 1)   
(delete-selection-mode 1)     
(show-paren-mode 1)

(setq
  make-backup-files nil
  auto-save-default nil
  create-lockfiles nil)

(recentf-mode 1)
(setq recentf-max-saved-items 50)

(global-display-line-numbers-mode 1)
(dolist (mode '(org-mode-hook term-mode-hook vterm-mode-hook))
  (add-hook mode (lambda () (display-line-numbers-mode 0))))

(savehist-mode 1)
(setq history-length 100)
(winner-mode 1)

;; 8. LOCAL OVERRIDES
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file) (load custom-file))

;; Set the default interpreter command for Org Babel
(setq org-babel-python-command "python3.14")

;; Set the interactive REPL shell interpreter to match
(setq python-shell-interpreter "python3.14")

(use-package aio
  :ensure t)

;; Set default margin widths (in character columns)
(setq-default left-margin-width 1
              right-margin-width 1)




;; Apply immediately to the current window
(set-window-buffer nil (current-buffer))


;;; init.el ends here

