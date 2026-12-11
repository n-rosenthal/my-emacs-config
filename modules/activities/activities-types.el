;;; activities/types.el --- Tipos para atividades (6-upla) -*- lexical-binding: t; -*-
;;; Commentary:
;;;  Definição da estrutura =activity=
;;; Code:

(require 'cl-lib)

(cl-defstruct activity
  "Representa uma atividade.
Campos:
- zid: identificador único (timestamp YYYYMMDDHHmm)
- start: horário de início (string, e.g.  \"08h30\")
- end: horário de término (string)
- name: nome curto da atividade
- description: descrição detalhada
- tags: lista de strings ou string com tags separadas por espaços"
  (zid "" :type string)
  (start "" :type string)
  (end "" :type string)
  (name "" :type string)
  (description "" :type string)
  (tags '() :type list)) ; será convertido para :tag1:tag2: no formato org

(provide 'activities-types)
;;; activities-types.el ends here
