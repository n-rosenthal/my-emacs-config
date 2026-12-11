;;; early-init.el --- Early initialization -*- lexical-binding: t; -*-

;; Loaded before package.el and the GUI is initialized.
;; Disabling early prevents flashing and speeds up startup.

;; Prevent package.el loading packages prior to init.el
(setq package-enable-at-startup nil)

;; Faster startup: disable UI elements before they're drawn
(push '(menu-bar-lines . 0)   default-frame-alist)
(push '(tool-bar-lines . 0)   default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)

;; Native compilation
(setq native-comp-speed 2
      native-comp-deferred-compilation t)

;; Responsive minibuffer
(setq resize-mini-windows t)

;;; early-init.el ends here