FROM alpine:3.24@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf as base

FROM base as build

RUN apk add --no-cache gcc libc-dev nasm make

WORKDIR /build

COPY Makefile chal.asm readflag.c ./

RUN make

FROM base as final

RUN apk add --no-cache shadow socat && \
    useradd --create-home jail && \
    apk del shadow

COPY --chown=root:root --from=build /build/readflag /

RUN chmod 111 /readflag

WORKDIR /home/jail
USER jail

COPY --from=build /build/chal .

CMD ["socat", "TCP-LISTEN:1337,reuseaddr,fork", "EXEC:/home/jail/chal"]