;;; ego-projects.el --- Gerenciamento de projetos (carrega submódulos) -*- lexical-binding: t; -*-
;;; Commentary:
;;  Ponto de entrada para o sistema de projetos. Carrega todos os módulos
;;  que implementam funcionalidades: constantes, leituras, notas e pessoas.
;;; Code:

(require 'projects/config)
(require 'projects/notes)
(require 'projects/persons)
(require 'projects/readings)

(provide 'ego-projects)
;;; ego-projects.el ends here
