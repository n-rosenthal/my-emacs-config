;;; my-definitions.el --- new, experimental emacs configurations -*- lexical-binding: t; -*-
;;; Commentary:
;;  Desenvolvimentos experimentais para a configuração do Emacs, org-mode etc.
;;; Code:

;; ~~~ zettelkasten utils ~~~
(defun my/zettelkasten-id ()
  "Return the current timestamp in zettelkasten id (=z-id=) format (YYYYMMDDhhmm)."
  (format-time-string "%Y%m%d%H%M"))

(defun my/insert-zettelkasten-id ()
  "Insert a =z-id= at point."
  (interactive)
  (insert (my/zettelkasten-id)))

(global-set-key (kbd "C-c z i") #'my/insert-zettelkasten-id)

;; ~~~ literate programming utils ~~~~
(defun my/markdown-codeblock-to-org ()
  "Convert a Markdown code block at point to an Org-mode source block.
The cursor must be inside or on the opening fence of a Markdown
code block delimited by triple backticks."
  (interactive)
  (save-excursion
    (let* ((fence-re  "^```")
           (open-re   "^```\\(\\w*\\)$")
           ;; Find the opening fence
           (open-pos  (progn
                        (end-of-line)
                        (re-search-backward open-re nil t)))
           (_ (unless open-pos
                (user-error "No opening Markdown code fence found")))
           (language  (match-string 1))
           (open-bol  (line-beginning-position))
           (open-eol  (line-end-position))
           ;; Find the closing fence
           (close-pos (progn
                        (forward-line 1)
                        (re-search-forward fence-re nil t)))
           (_ (unless close-pos
                (user-error "No closing Markdown code fence found")))
           (close-bol (line-beginning-position))
           (close-eol (line-end-position)))

      ;; Replace closing fence first (so earlier positions stay valid)
      (delete-region close-bol (+ close-eol 1))
      (goto-char close-bol)
      (insert "#+END_SRC\n")

      ;; Replace opening fence
      (delete-region open-bol (+ open-eol 1))
      (goto-char open-bol)
      (insert (if (string-empty-p language)
                  "#+BEGIN_SRC\n"
                (format "#+BEGIN_SRC %s\n" language))))))



;; ~~~ screenshot saver & inserter ~~~
;; constantes
(defcustom org-insert-screenshot-dir "~/Pictures/Screenshots/"
  "Directory to search for the most recent screenshot."
  :type 'directory
  :group 'org-insert-screenshot)

(defcustom org-insert-screenshot-extensions '("png" "jpg" "jpeg" "gif" "webp" "bmp" "tiff")
  "List of image file extensions to consider as screenshots."
  :type '(repeat string)
  :group 'org-insert-screenshot)

(defun org-insert-screenshot--find-latest ()
  "Return the path of the most recently modified image in `org-insert-screenshot-dir'.
Returns nil if the directory is empty or contains no image files."
  (let* ((dir (expand-file-name org-insert-screenshot-dir))
         (pattern (concat ".*\\.\\("
                          (mapconcat #'identity org-insert-screenshot-extensions "\\|")
                          "\\)$"))
         (files (and (file-directory-p dir)
                     (seq-filter
                      (lambda (f)
                        (and (file-regular-p f)
                             (string-match-p pattern (downcase f))))
                      (directory-files dir t nil t)))))
    (when files
      (car (sort files
                 (lambda (a b)
                   (time-less-p (file-attribute-modification-time (file-attributes b))
                                (file-attribute-modification-time (file-attributes a)))))))))
 
(defun org-insert-screenshot--org-dir ()
  "Return the directory of the current org buffer's file.
Signals an error if the buffer is not visiting a file."
  (unless (buffer-file-name)
    (user-error "Current buffer is not visiting a file; save it first"))
  (file-name-directory (buffer-file-name)))
 
;;;###autoload
(defun my/org-insert-screenshot ()
  "Insert the most recent screenshot into the current org-mode file.
 
Steps:
1. Finds the newest image in `org-insert-screenshot-dir'.
2. Prompts for a destination filename (without extension).
3. Copies the image to the directory containing the current org file.
4. Inserts an #+ATTR_ORG and [[file:...]] link at point, then displays it."
  (interactive)
  (unless (derived-mode-p 'org-mode)
    (user-error "This command must be run in an org-mode buffer"))
 
  ;; Step 1: Find the latest screenshot
  (let* ((src (org-insert-screenshot--find-latest)))
    (unless src
      (user-error "No image files found in %s" org-insert-screenshot-dir))
 
    (let* ((src-ext    (file-name-extension src))
           (org-dir    (org-insert-screenshot--org-dir))
 
           ;; Step 2: Ask for a name
           (default-name (file-name-base src))
           (input-name   (read-string
                          (format "Image name (default: %s): " default-name)
                          nil nil default-name))
           (clean-name   (if (string-empty-p (string-trim input-name))
                             default-name
                           (string-trim input-name)))
           ;; Ensure the extension is preserved
           (dest-name    (if (string-suffix-p (concat "." src-ext) clean-name)
                             clean-name
                           (concat clean-name "." src-ext)))
           (dest         (expand-file-name dest-name org-dir)))
 
      ;; Step 3: Copy the image
      (when (and (file-exists-p dest)
                 (not (y-or-n-p (format "%s already exists. Overwrite? " dest-name))))
        (user-error "Aborted"))
      (copy-file src dest t)
      (message "Copied %s → %s" (file-name-nondirectory src) dest-name)
 
      ;; Step 4: Insert the org link at point
      (insert (format "#+ATTR_ORG: :width 600\n[[file:%s]]" dest-name))
      (org-display-inline-images nil t (line-beginning-position 0) (point)))))

(provide 'my-definitions)
;;; my-definitions.el ends here
