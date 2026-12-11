#!/usr/bin/env bash

export CGO_ENABLED=1 GOOS=linux GOARCH=amd64 CC='zig cc -target x86_64-linux' CXX='zig c++ -target x86_64-linux' AR='zig ar'

go -C source build -trimpath -ldflags '-s -w' -tags netgo,osusergo -o ../handout/protocols