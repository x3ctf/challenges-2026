FROM ubuntu:26.04

RUN apt update && apt install -y golang-go git python3 python3-flask zig
# set up patched go
RUN git clone https://github.com/golang/go --revision=74f57fa2fc09dd419c7ec6e907f212c09de5edbf --depth=1 /usr/local/go
WORKDIR /usr/local/go/src
COPY go.patch ./
RUN git apply go.patch
RUN bash make.bash
RUN cp /usr/local/go/bin/go /usr/local/go/bin/gofmt /usr/bin

# setup builder + flask
COPY app.py gen_bin.py gen_rand.py go.mod main.go /app/

WORKDIR /app
ENTRYPOINT [ "/app/app.py"]
