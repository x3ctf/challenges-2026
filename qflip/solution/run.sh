#!/bin/sh
# usage: ./run.sh HOST PORT
docker build -t qflip-exploit .
docker run --rm -it --network host -e HOST=$1 -e PORT=$2 qflip-exploit
