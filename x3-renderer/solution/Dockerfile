FROM node:24-alpine@sha256:da569d43a16b0fb87cfd57abdbf55e8bf7175a19683ebca4328bbddb68061a4c

WORKDIR /exploit
COPY exploit.mjs attacker.html ./

ENV BOT_URL="http://bot:3000" \
    ATTACKER_URL="http://solver:8080" \
    CHALLENGE_URL="http://challenge/" \
    PORT="8080"

EXPOSE 8080
CMD ["node", "exploit.mjs"]
