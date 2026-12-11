;;; ego-journal.el --- Journal + Time Tracking (ponto de entrada) -*- lexical-binding: t; -*-
;;; Commentary:
;;;   Carrega os submódulos do ego-journal e registra os keybindings globais.
;;;   Estrutura:
;;;     ~/.emacs.d/modules/journal/config.el      – customs, constantes, template, abertura
;;;     ~/.emacs.d/modules/journal/entries.el     – criação de entradas
;;;     ~/.emacs.d/modules/journal/activities.el  – tabela de atividades e fix-structure
;;;
;;;   Para integração com o General-Dynamic-Dashboard, veja ego-gdd.el.

;;; Code:

(require 'journal/config)
(require 'journal/entries)

;;;; KEYBINDINGS

(global-set-key (kbd "C-c e j") #'ego/journal-open)
(global-set-key (kbd "C-c e e") #'ego/journal-new-entry)
(global-set-key (kbd "C-c e a") #'ego/journal-add-activity)
(global-set-key (kbd "C-c e f") #'ego/fix-structure)

(provide 'ego-journal)
;;; ego-journal.el ends here
