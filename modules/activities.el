;;; activities.el --- Ponto de entrada para o módulo de atividades -*- lexical-binding: t; -*-
;;; Commentary:
;;; Code:

(let ((dir (macroexp-file-name)))
  (when dir
    (add-to-list 'load-path (expand-file-name "activities" (file-name-directory dir)))))

(require 'activities-config)
(require 'activities-types)
(require 'activities-lib)
(require 'activities-engine)

(message "Módulo Activities carregado. Use M-x activities-new-activity")

(provide 'activities)
;;; activities.el ends here
