;;; library/strlib.el --- métodos utilitários para interface com strings  -*- lexical-binding: t; -*-
;;; COMMENTARY:

;;; CODE:

(defun strlib/contains (s sub)
  "Retorna T se a substring SUB aparece em S; NIL caso contrário."
  (and
   ;; se =s= é uma string && se =sub= é uma string
   (stringp s) (stringp sub)
   ;; se =sub= estiver contido em =s=, retorne T
   ;; caso contrário, retorne NIL
   (if (string-search sub s) t nil)))

(defun strlib/position (s sub)
  "Retorna o índice da primeira ocorrência de SUB em S, ou -1."
  (or (and (stringp s) (stringp sub) (string-search sub s)) -1))

(defun strlib/clip (s sub idx)
  "Remove a ocorrência de SUB em S na posição IDX."
  (let ((end (+ idx (length sub))))
    (if (and (stringp s) (stringp sub)
             (>= idx 0) (<= end (length s))
             (string= (substring s idx end) sub))
        (concat (substring s 0 idx) (substring s end))
      s)))

(provide 'library/strlib)
;;; library/strlib ends here
