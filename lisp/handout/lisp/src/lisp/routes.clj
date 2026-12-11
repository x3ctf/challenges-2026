(ns lisp.routes
  (:require
   [ring.util.response :as response]
   [clojure.string :as str]
   [lisp.state :refer [app-settings]]))

;; some utils
(def themes
  {"dark"  {:bg "#333" :fg "#eee" :accent "#5390eb"}
   "light" {:bg "#fff" :fg "#111" :accent "#1c60f0"}})

(defn escape [s]
  (-> (str s)
      (str/replace "&" "&amp;")
      (str/replace "<" "&lt;")
      (str/replace ">" "&gt;")
      (str/replace "\"" "&quot;")))
;; end some utils :)


;; normal routes
(defn debug-headers [request]
  (let [headers (:headers request)
        header-strings (for [[name value] headers]
                         (str name ": " value))]
    (-> (response/response (clojure.string/join "\n" header-strings))
        (response/content-type "text/plain"))))

(defn debug-session [request]
  (let [session (:session request)]
    (-> (response/response (pr-str session))
        (response/content-type "text/plain"))))

(defn set-theme [request]
  (let [choice (get-in request [:params "theme"])
        valid  (when (contains? themes choice) choice)]
    (if valid
      (-> (response/redirect "/")
          (assoc :session
                 (merge (:session request) (update-keys (:params request) keyword))))
      (-> (response/response "Bad request")
          (response/status 400)))))

(defn home [request]
  (let [name  (:site-name @app-settings "lisp")
        theme (or (get themes (get-in request [:session :theme]))
                  (get themes (:theme @app-settings))
                  (themes "dark"))]
    (-> (response/response
         (format
          "<!doctype html>
<html>
<head>
  <meta charset=\"utf-8\">
  <title>%s</title>
  <style>
    :root {--bg: %s; --fg: %s; --accent: %s;}
    body {margin: 0; min-height: 100vh; display: grid; place-items: center;
        font-family: sans-serif; background: var(--bg); color: var(--fg);}
    .card {text-align: center;}
    h1 {margin: 0 0 .1rem;}
    .tinynote {position: absolute; bottom: 1rem; right: 1rem;}
  </style>
</head>
<body>
  <div class=card>
    <h1 style='font: monospace;'>(= (love? <span style='color: var(--accent);'>%s</span>) true)<br/>
    <p style='font-size: .9rem; color: #87caa1'>;; especially ones that run on the jvm</p></h1>
    <p class='tinynote'>theme: %s</p>
  </div>
  <script>
   
  </script>
</body>
</html>"
          (escape name) (:bg theme) (:fg theme) (:accent theme)
          (escape name) (escape (:theme @app-settings "dark"))))
        (response/content-type "text/html"))))
;; end normal routes :)

