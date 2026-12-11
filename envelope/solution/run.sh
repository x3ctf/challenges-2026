#!/bin/sh

docker build -t app-exploit .
docker run --rm -it --network host -e TARGET=$1 app-exploit