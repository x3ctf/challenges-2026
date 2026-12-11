# When choosing the base image, especially for pwn challenges, make sure that you pin your image tag
# with a sha hash - that is the only way to ensure that the environment will be the same for the player
# locally and remote (even if some time passes between challenge development and challenge release)
FROM ubuntu:26.04@sha256:2431ef40ba297198424288808116592542a461063c4abe97e2bbe048582b8d49 AS builder

# If you need to install packages, add these lines to freeze package versions and maintain reproducibility
ADD --chmod=0755 --checksum=sha256:c125df9762b0c7233459087bb840c0e5dbfc4d9690ee227f1ed8994f4d51d2e0 \
    https://raw.githubusercontent.com/reproducible-containers/repro-sources-list.sh/v0.1.4/repro-sources-list.sh \
    /usr/local/bin/repro-sources-list.sh
RUN repro-sources-list.sh

RUN apt-get update && apt-get install -y golang-go zig

WORKDIR /app
COPY go.mod go.sum main.go build.sh ./
RUN [ "bash", "build.sh" ]

FROM scratch
COPY --from=builder /app/protocols /

ENTRYPOINT [ "/protocols" ]
