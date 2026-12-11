#!/bin/sh

docker build -t lucky-primes-solve .
docker run --rm -it lucky-primes-solve
