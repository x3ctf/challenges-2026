(ns lisp.middleware)

(defn admin? [request]
  (= :admin (keyword (get-in request [:session :role]))))

(defn wrap-log [handler]
  (fn [request]
    (let [start     (System/currentTimeMillis)
          res  (handler request)
          ms        (- (System/currentTimeMillis) start)]
      (println
       (format "%s %s -> %s (%dms)"
               (name (:request-method request)) (:uri request) (:status res) ms))
      res)))