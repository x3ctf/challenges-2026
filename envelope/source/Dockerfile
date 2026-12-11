FROM ubuntu:24.04

RUN apt-get update && apt-get install -y python3 python3-flask

WORKDIR /app
COPY app/ /app
ENTRYPOINT [ "python3", "app.py" ]
