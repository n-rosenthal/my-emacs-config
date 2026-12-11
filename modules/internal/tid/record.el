(cl-defstruct tid
  "Representa um registro do banco TID — uma referência a um
documento (ou heading) Org, materializada a partir de tid_records
(§1.5) mais as tags associadas (tid_tags, §1.5)."

  ;; chave primária
  id

  ;; tipo do objeto (Journal, Person, Project, Task, ...).
  ;; Para notas sincronizadas via Org-roam, é sempre derivado da
  ;; propriedade DOCTYPE da nota — ver § 13, "Convenção: DOCTYPE
  ;; define o type do registro".
  type

  ;; UUID do Org-roam (org-id). Único quando presente; pode ser nil
  ;; para registros que não correspondem a uma nota Org-roam.
  roam-id

  ;; ------------------------------------------------------------
  ;; Campos de referência ao documento — o que era "metadata solta"
  ;; nas versões anteriores, agora primeira classe (§1.1).
  ;; ------------------------------------------------------------

  ;; caminho absoluto do arquivo .org
  file

  ;; título da nota ou do heading
  title

  ;; 0 = nó de nível de arquivo (a nota inteira); N = heading de
  ;; nível N dentro do arquivo. Distingue "a nota X" de "a subseção Y
  ;; dentro da nota X", que na prática do Org-roam são ambos nós.
  level

  ;; lista de tags próprias do heading/arquivo (não incluindo
  ;; herança); persistida em tid_tags, não como coluna escalar.
  tags

  ;; estado TODO (ex. "TODO", "DONE"), ou nil se não aplicável
  todo-state

  ;; prioridade Org (ex. ?A, ?B, ?C), ou nil
  priority

  ;; SCHEDULED / DEADLINE, como timestamp Emacs ou nil
  scheduled
  deadline

  ;; hash (sha1) do conteúdo do documento/heading na última
  ;; sincronização — permite distinguir "o arquivo foi tocado" de "o
  ;; conteúdo realmente mudou". Ver § 13.
  content-hash

  ;; ------------------------------------------------------------
  ;; Identidade, hierarquia, ciclo de vida
  ;; ------------------------------------------------------------

  ;; relacionamento
  parent-id

  ;; timestamps
  created-at
  updated-at

  ;; estado
  deleted-p

  ;; propriedades extras não modeladas explicitamente acima —
  ;; catch-all, serializado como s-expression (prin1-to-string) na
  ;; coluna =metadata= (§1.5). Deve ser pequeno: qualquer campo usado
  ;; com frequência merece virar coluna de verdade, como os acima.
  metadata)

(provide 'tid/record)
;;; tid-record.el ends here
