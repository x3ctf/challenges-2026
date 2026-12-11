#!/bin/sh

docker build -t polyd-solve .
docker run --rm polyd-solve
