#!/bin/sh
# usage: ./run.sh EXPLOIT_URL [BOT_URL] [DNS_HOST:PORT] [SHOP_ENDPOINT] [CDN_ENDPOINT] [DOCKER_NETWORK]
#
# EXPLOIT_URL must be a public HTTPS URL that forwards to port 8080 of this container.
# Remote: ./run.sh https://<tunnel> https://<bot-url> <dns-host>:<dns-port> <shop-host>:1337 <cdn-host>:<cdn-port> bridge
# Local:  ./run.sh https://<tunnel>   (defaults target source/docker-compose.yml)
set -e
cd "$(dirname "$0")"
docker build -q -t x3-shop-solution . >/dev/null
docker run --rm -p 8080:8080 --network "${6:-x3-shop_default}" x3-shop-solution \
  --exploit-url "$1" \
  --bot "${2:-http://bot:3000}" \
  --dns "${3:-dns:53}" \
  --shop "${4:-x3.net:443}" \
  --cdn "${5:-cdn.x3.net:80}"
