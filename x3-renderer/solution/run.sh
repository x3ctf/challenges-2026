#!/bin/sh
# Usage: ./run.sh [BOT_URL] [ATTACKER_URL] [CHALLENGE_URL] [DOCKER_NETWORK]
#
# Local (source/ or handout/ running with docker compose):
#   ./run.sh
# Remote: expose port 8080 of this machine over HTTPS (e.g. a tunnel) and pass that URL:
#   ./run.sh https://<bot-url> https://<your-https-tunnel> https://<renderer-url>/ bridge

docker build -t x3-renderer-exploit .
docker run --rm \
  --network "${4:-x3-renderer_default}" \
  --network-alias solver \
  -p 8080:8080 \
  -e BOT_URL="${1:-http://bot:3000}" \
  -e ATTACKER_URL="${2:-http://solver:8080}" \
  -e CHALLENGE_URL="${3:-http://challenge/}" \
  x3-renderer-exploit
