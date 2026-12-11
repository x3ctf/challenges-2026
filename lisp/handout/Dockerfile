FROM clojure:temurin-21-lein AS build
WORKDIR /build

COPY lisp/project.clj .
RUN lein deps

COPY lisp/ .
RUN lein uberjar

FROM eclipse-temurin:21-jre
WORKDIR /app

COPY --from=build /build/target/app.jar app.jar
COPY run.sh .

EXPOSE 5000
CMD ["./run.sh"]