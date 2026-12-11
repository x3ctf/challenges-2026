#============================================================================
# Create qemu base image

FROM debian:bookworm-slim AS qemu-base

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        wget \
        qemu-system-x86 \
        qemu-utils \
        sshpass \
        openssh-client \
        unzip \
        git \
        tmux curl gpg apt-transport-https openssl ca-certificates && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

COPY ./talos/ /talos/

WORKDIR /app

RUN curl -sL https://talos.dev/install | sh

RUN curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
RUN mv kubectl /sbin/kubectl
RUN chmod +x /sbin/kubectl

RUN curl --proto '=https' --tlsv1.2 -fsSL https://get.opentofu.org/install-opentofu.sh -o /tmp/install-opentofu.sh && \
    chmod +x /tmp/install-opentofu.sh && \
    /tmp/install-opentofu.sh --install-method standalone && \
    rm /tmp/install-opentofu.sh
RUN apt-get update && apt-get install -y --no-install-recommends zstd && \
    apt-get clean && rm -rf /var/lib/apt/lists/*
RUN wget --no-check-certificate -O /tmp/metal.raw.zst https://github.com/siderolabs/talos/releases/download/v1.10.6/metal-amd64.raw.zst && \
    zstd -d /tmp/metal.raw.zst && \
    qemu-img convert -f raw -O qcow2 /tmp/metal.raw /app/talos-base.qcow2 && \
    rm /tmp/metal.raw

#============================================================================
# Extract registry binary from official image
FROM registry:2 AS registry-bin

#============================================================================
# Pre-cache all K8s container images into a local registry
FROM debian:bookworm-slim AS registry-cache
RUN apt-get update && apt-get install -y --no-install-recommends wget ca-certificates && \
    apt-get clean && rm -rf /var/lib/apt/lists/*
COPY --from=registry-bin /bin/registry /usr/local/bin/registry
RUN wget -qO- https://github.com/google/go-containerregistry/releases/download/v0.20.3/go-containerregistry_Linux_x86_64.tar.gz \
    | tar -xz -C /usr/local/bin crane
RUN mkdir -p /var/lib/registry && \
    printf 'version: 0.1\nstorage:\n  filesystem:\n    rootdirectory: /var/lib/registry\nhttp:\n  addr: :5000\n' > /tmp/reg.yml && \
    registry serve /tmp/reg.yml & sleep 2 && \
    crane copy ghcr.io/siderolabs/kubelet:v1.33.3 localhost:5000/siderolabs/kubelet:v1.33.3 --insecure && \
    crane copy ghcr.io/siderolabs/flannel:v0.26.7 localhost:5000/siderolabs/flannel:v0.26.7 --insecure && \
    crane copy gcr.io/etcd-development/etcd:v3.5.21 localhost:5000/etcd-development/etcd:v3.5.21 --insecure && \
    crane copy registry.k8s.io/kube-apiserver:v1.33.3 localhost:5000/kube-apiserver:v1.33.3 --insecure && \
    crane copy registry.k8s.io/kube-controller-manager:v1.33.3 localhost:5000/kube-controller-manager:v1.33.3 --insecure && \
    crane copy registry.k8s.io/kube-scheduler:v1.33.3 localhost:5000/kube-scheduler:v1.33.3 --insecure && \
    crane copy registry.k8s.io/kube-proxy:v1.33.3 localhost:5000/kube-proxy:v1.33.3 --insecure && \
    crane copy registry.k8s.io/coredns/coredns:v1.12.1 localhost:5000/coredns/coredns:v1.12.1 --insecure && \
    crane copy registry.k8s.io/pause:3.10 localhost:5000/pause:3.10 --insecure && \
    crane copy ghostplant/webshell localhost:5000/ghostplant/webshell --insecure && \
    # crane copy reg.kyverno.io/kyverno/kyvernopre:v1.17.0 localhost:5000/kyverno/kyvernopre:v1.17.0 --insecure && \
    kill %1 || true

#============================================================================
# Download & customize router's disk-image

FROM qemu-base AS router-disk

# install virt-customize
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        qemu-user-static \
        linux-image-amd64 \
        linux-headers-amd64 \
        libguestfs-tools && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

RUN wget --no-check-certificate -O /router.qcow2 https://dl-cdn.alpinelinux.org/alpine/v3.21/releases/cloud/nocloud_alpine-3.21.2-x86_64-bios-tiny-r0.qcow2 && \
    qemu-img resize /router.qcow2 2G

COPY ./router_setup.sh /setup.sh
RUN virt-customize -a /router.qcow2 \
        --root-password password:gfdhkjshgkfjdhglkjfsdhglkjdfshglkjdfhsgkfjdshg \
        --upload /setup.sh:/setup.sh \
        --run-command "sh /setup.sh" && \
    rm -r /var/tmp/.guestfs-*

COPY ./talos/ /talos/
RUN virt-customize -a /router.qcow2 \
        --upload /talos/controlplane.yaml:/var/www/localhost/htdocs/cp.yml \
        --upload /talos/talosconfig:/talosconfig \
        --upload /talos/worker.yaml:/var/www/localhost/htdocs/w.yml \
        --upload /talos/worker1.yaml:/var/www/localhost/htdocs/w1.yml \
        --upload /talos/worker2.yaml:/var/www/localhost/htdocs/w2.yml && \
    rm -rf /var/tmp/.guestfs-*

# local registry
COPY --from=registry-bin /bin/registry /tmp/registry
COPY --from=registry-cache /var/lib/registry /tmp/registry-data
RUN printf 'version: 0.1\nstorage:\n  filesystem:\n    rootdirectory: /var/lib/registry-data\nhttp:\n  addr: :5000\n' > /tmp/registry-config.yml && \
    virt-customize -a /router.qcow2 \
        --upload /tmp/registry:/usr/local/bin/registry \
        --run-command "chmod +x /usr/local/bin/registry" \
        --mkdir /etc/registry \
        --upload /tmp/registry-config.yml:/etc/registry/config.yml \
        --copy-in /tmp/registry-data:/var/lib/ \
        --write /etc/local.d/registry.start:"#!/bin/sh\n/usr/local/bin/registry serve /etc/registry/config.yml &\n" \
        --run-command "chmod +x /etc/local.d/registry.start" && \
    rm -rf /var/tmp/.guestfs-*

#============================================================================

FROM qemu-base AS challenge

COPY --from=router-disk /router.qcow2 /app/router.qcow2

COPY custom-startup.sh /custom-startup.sh
COPY main.tf /main.tf

RUN cd / && tofu init -input=false

COPY bootstrap/ /manifests

ENV FLAG=flag{fakeflag}
ENV ENABLE_SOCKS=false

EXPOSE 80
ENTRYPOINT ["/usr/bin/bash", "/custom-startup.sh"]
