(ns lisp.core
  (:gen-class)
  (:require [clojure.string :as str]
            [ring.adapter.jetty :as jetty]
            [ring.middleware.params :as params]
            [ring.middleware.session :as session]
            [ring.util.response :as response]
            [lisp.routes :as routes]
            [lisp.middleware :as middleware]
            [lisp.admin :as admin-routes]))


(defn app [request]
  (let [routes {"/"              routes/home
                "/debug/headers" routes/debug-headers
                "/debug/session" routes/debug-session
                "/theme"         routes/set-theme}
        uri (:uri request)]
    (cond
      (contains? routes uri)          ((routes uri) request)
      (str/starts-with? uri "/admin") (admin-routes/admin-handler request)
      :else                           (-> (response/response "Not Found") (response/status 404)))))

(defn -main [& args]
  (jetty/run-jetty
   (->
    ;; read https://clojure.org/guides/threading_macros#thread-first
    ;; tell me that ain't beautiful ;)
    app
    params/wrap-params
    session/wrap-session
    middleware/wrap-log)
   {:port 5000}))