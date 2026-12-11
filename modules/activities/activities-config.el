;;; activities-config.el --- Configuração do sistema de atividades -*- lexical-binding: t; -*-
;;; Commentary:
;;;  Definição do grupo =activities=, lista de tags (muito incompleta)
;;;  nome da seção de atividades em journals;
;;;  colunas para uma =tabela de atividades=;

;;; Code:
(require 'cl-lib)

(defgroup activities nil
  "Sistema de atividades baseado em ZID."
  :group 'applications
  :prefix "activities-")

(defcustom activities-default-tags '("work" "personal")
  "Lista de tags padrão para novas atividades."
  :type '(repeat string)
  :group 'activities)

(defcustom activities-table-name "Atividades"
  "Nome da seção (headline) que contém a tabela de atividades no journal."
  :type 'string
  :group 'activities)

(defcustom activities-columns '(zid inicio fim nome descricao tags)
  "Colunas da tabela de atividades na ordem desejada."
  :type '(repeat symbol)
  :group 'activities)

(provide 'activities-config)
;;; activities-config.el ends here
