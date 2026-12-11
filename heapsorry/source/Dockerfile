FROM ubuntu:22.04

RUN apt-get update && apt-get install -y --no-install-recommends socat \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --user-group ctf

WORKDIR /challenge
COPY src/main /challenge/main
RUN chmod 755 /challenge/main
COPY start.sh /start.sh
RUN chmod 755 /start.sh
EXPOSE 1337
ENTRYPOINT ["/start.sh"]
