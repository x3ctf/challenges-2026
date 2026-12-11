(ns lisp.state)

;; where we keep our app's atoms

(defonce app-settings
  ; https://clojuredocs.org/clojure.core/atom
  (atom {:site-name "lisp"
         :theme     "dark"}))