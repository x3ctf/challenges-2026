(ns lisp.admin
  (:require [ring.util.response :refer [response status]]
            [lisp.middleware :refer [admin?]]
            [lisp.state :refer [app-settings]]))

(defn import-settings [request]
  (let [body (slurp (:body request))
        settings (read-string body)]
    (reset! app-settings settings)
    (-> (response (str "imported " (count settings) " settings"))
        (status 200))))

(def admin-handler
  (fn [request]
    (if (admin? request)
      ;; let go
      (case [(:request-method request) (:uri request)]
        [:post "/admin/import"] (import-settings request)
        (-> (response "Not Found") (status 404)))
      ;; block
      (-> (response "Forbidden") (status 403)))))