#!/usr/bin/sh

# ====================================================
# Start Router-VM

tmux new-session -d -s router \
  qemu-system-x86_64 \
    -enable-kvm \
    -m 512 \
    -smp cpus=2,cores=2,threads=1,sockets=1 \
    -cpu host \
    -drive file=/app/router.qcow2,format=qcow2 \
    -netdev user,id=net0,hostfwd=tcp::80-:80,hostfwd=tcp::2222-:22,hostfwd=tcp::6443-:6443,hostfwd=tcp::50000-:50000,hostfwd=tcp::50001-:50001,hostfwd=tcp::50002-:50002,hostfwd=tcp::8443-:8443,hostfwd=tcp::8444-:8444 \
      -device virtio-net-pci,netdev=net0 \
    -netdev socket,id=net1,listen=:10001 \
      -device virtio-net-pci,netdev=net1 \
    -netdev socket,id=net2,listen=:10002 \
      -device virtio-net-pci,netdev=net2 \
    -netdev socket,id=net3,listen=:10003 \
      -device virtio-net-pci,netdev=net3 \
    -monitor unix:/tmp/qemu-monitor-router.sock,server,nowait \
    -nographic

# Wait for QEMU sockets to be listening
echo "Waiting for router QEMU sockets..."
for i in $(seq 1 30); do
    if timeout 1 bash -c 'echo > /dev/tcp/127.0.0.1/10001' 2>/dev/null && \
       timeout 1 bash -c 'echo > /dev/tcp/127.0.0.1/10002' 2>/dev/null && \
       timeout 1 bash -c 'echo > /dev/tcp/127.0.0.1/10003' 2>/dev/null; then
        echo "QEMU sockets ready after ~${i}s"
        break
    fi
    sleep 1
done

# ====================================================
# Start Talos VMs

# Create copy-on-write disks 
qemu-img create -f qcow2 -b /app/talos-base.qcow2 -F qcow2 /app/controlplane.qcow2 10G
qemu-img create -f qcow2 -b /app/talos-base.qcow2 -F qcow2 /app/worker1.qcow2 10G
qemu-img create -f qcow2 -b /app/talos-base.qcow2 -F qcow2 /app/worker2.qcow2 10G

# Control plane (192.168.0.10)
tmux new-session -d -s controlplane \
  qemu-system-x86_64 \
    -enable-kvm -m 2048 -smp cpus=2,cores=2,threads=1,sockets=1 -cpu host \
    -drive file=/app/controlplane.qcow2,format=qcow2,if=virtio \
    -nographic \
    -netdev socket,id=lan,connect=127.0.0.1:10001 \
        -device virtio-net-pci,netdev=lan,mac=52:54:00:bb:bb:02

echo "Started controlplane VM"

# Worker 1 (192.168.0.11)
tmux new-session -d -s worker1 \
  qemu-system-x86_64 \
    -enable-kvm -m 2048 -smp cpus=2,cores=2,threads=1,sockets=1 -cpu host \
    -drive file=/app/worker1.qcow2,format=qcow2,if=virtio \
    -nographic \
    -netdev socket,id=lan,connect=127.0.0.1:10002 \
        -device virtio-net-pci,netdev=lan,mac=52:54:00:bb:bb:03

echo "Started worker1 VM"

# Worker 2 (192.168.0.12)
tmux new-session -d -s worker2 \
  qemu-system-x86_64 \
    -enable-kvm -m 2048 -smp cpus=2,cores=2,threads=1,sockets=1 -cpu host \
    -drive file=/app/worker2.qcow2,format=qcow2,if=virtio \
    -nographic \
    -netdev socket,id=lan,connect=127.0.0.1:10003 \
        -device virtio-net-pci,netdev=lan,mac=52:54:00:bb:bb:04

echo "Started worker2 VM"

# ====================================================

echo ""
echo "Waiting for control plane maintenance mode API..."
for i in $(seq 1 120); do
    if talosctl apply-config --insecure --nodes 127.0.0.1 --file /talos/controlplane.yaml 2>/dev/null; then
        echo "Control plane config applied after ~${i}s"
        break
    fi
    if [ "$i" -eq 120 ]; then
        echo "WARNING: Timed out waiting for control plane maintenance API"
    fi
    sleep 1
done

# Apply worker configs in background while control plane transitions to running mode
echo "Applying worker configs in background..."
(
    for i in $(seq 1 120); do
        if talosctl apply-config --insecure --nodes 127.0.0.1:50001 --file /talos/worker1.yaml 2>/dev/null; then
            echo "Worker 1 config applied after ~${i}s"
            break
        fi
        sleep 1
    done
) &

(
    for i in $(seq 1 120); do
        if talosctl apply-config --insecure --nodes 127.0.0.1:50002 --file /talos/worker2.yaml 2>/dev/null; then
            echo "Worker 2 config applied after ~${i}s"
            break
        fi
        sleep 1
    done
) &

# ====================================================
# Auto-bootstrap the cluster

# Write internal talosconfig (endpoints via localhost port forwarding)
cat > /tmp/talosconfig <<'TALOSEOF'
context: tink
contexts:
    tink:
        endpoints:
            - 127.0.0.1
        nodes:
            - 192.168.0.10
        ca: LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1JSUJQekNCOHFBREFnRUNBaEVBdXJjVFhmYVRySjlwL2Nmc3NtaTB5VEFGQmdNclpYQXdFREVPTUF3R0ExVUUKQ2hNRmRHRnNiM013SGhjTk1qVXdPVEF6TURjeE5EQXpXaGNOTXpVd09UQXhNRGN4TkRBeldqQVFNUTR3REFZRApWUVFLRXdWMFlXeHZjekFxTUFVR0F5dGxjQU1oQUs2b3hsWkl2NDY2YVUvVmZjV0ROQXdJMUU1c0dBVEhlNFNzCjhiamU3SG1qbzJFd1h6QU9CZ05WSFE4QkFmOEVCQU1DQW9Rd0hRWURWUjBsQkJZd0ZBWUlLd1lCQlFVSEF3RUcKQ0NzR0FRVUZCd01DTUE4R0ExVWRFd0VCL3dRRk1BTUJBZjh3SFFZRFZSME9CQllFRkt6K0RVdXBYV0FEREJ4NQprRXU4QnVQTGk4YUJNQVVHQXl0bGNBTkJBQ0EyU1pNZ01rN2Y3WHl1bnBXZjFxblVLZ255bGN4MDJNd3hOQ2tGCnIvdnQ5MWFNazNqVVhUczNsckpvZVNBRE05VGdhQmRtTFhHcEdpR2lnbGRENkFJPQotLS0tLUVORCBDRVJUSUZJQ0FURS0tLS0tCg==
        crt: LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1JSUJLVENCM0tBREFnRUNBaEVBaGcwUS8yejh0cFRZczNVZ0x4SzBYREFGQmdNclpYQXdFREVPTUF3R0ExVUUKQ2hNRmRHRnNiM013SGhjTk1qVXdPVEF6TURjeE5EQXpXaGNOTWpZd09UQXpNRGN4TkRBeldqQVRNUkV3RHdZRApWUVFLRXdodmN6cGhaRzFwYmpBcU1BVUdBeXRsY0FNaEFBZHV6Vm04a3hndXhOTlY1RjJla1hQSHZCM1phVmxMCmp2a2VmdFYvdlZhcG8wZ3dSakFPQmdOVkhROEJBZjhFQkFNQ0I0QXdFd1lEVlIwbEJBd3dDZ1lJS3dZQkJRVUgKQXdJd0h3WURWUjBqQkJnd0ZvQVVyUDROUzZsZFlBTU1ISG1RUzd3RzQ4dUx4b0V3QlFZREsyVndBMEVBbnJLUApzNnp5K2FYdFhZWkg1bWNuS3NzT015Q25BYy9VaGFrbVh5K0lKTVEwcUJVeUhGK2FiTjlkWnJnK0U0ZjJ0RGV5CkJaZWVabkVYelB3dTU0a3REZz09Ci0tLS0tRU5EIENFUlRJRklDQVRFLS0tLS0K
        key: LS0tLS1CRUdJTiBFRDI1NTE5IFBSSVZBVEUgS0VZLS0tLS0KTUM0Q0FRQXdCUVlESzJWd0JDSUVJSW9FeWh3dnprTCtvODY1VklHZWRGL2QxeUE2YkgvWUdSbWtEUWlFVm1EYgotLS0tLUVORCBFRDI1NTE5IFBSSVZBVEUgS0VZLS0tLS0K
TALOSEOF

TALOSCONFIG=/tmp/talosconfig

echo ""
echo "Waiting for Talos mTLS API on control plane..."
for i in $(seq 1 90); do
    if talosctl --talosconfig "$TALOSCONFIG" --nodes 192.168.0.10 version 2>/dev/null | grep -q "NODE:"; then
        echo "Talos API is ready after ~${i}s"
        break
    fi
    if [ "$i" -eq 90 ]; then
        echo "WARNING: Timed out waiting for Talos API"
    fi
    echo "  Waiting for Talos API... (attempt $i)"
    sleep 1
done

echo "Bootstrapping etcd..."
for attempt in $(seq 1 10); do
    if talosctl --talosconfig "$TALOSCONFIG" --nodes 192.168.0.10 bootstrap 2>/dev/null; then
        echo "Bootstrap initiated"
        break
    fi
    echo "  Bootstrap attempt $attempt failed, retrying..."
    sleep 3
done

# Wait for etcd to be healthy
echo "Waiting for etcd and Kubernetes..."
for i in $(seq 1 120); do
    if talosctl --talosconfig "$TALOSCONFIG" --nodes 192.168.0.10 service 2>/dev/null | grep -q "etcd.*Running.*OK"; then
        echo "Etcd is healthy, Kubernetes starting..."
        echo "Cluster is up"
        break
    fi
    sleep 1
done

# Wait for background worker config jobs to finish
wait

# ====================================================
# Extract kubeconfig and wait for Kubernetes API

export KUBECONFIG="/tmp/kubeconfig"
talosctl --talosconfig "$TALOSCONFIG" kubeconfig /tmp/kubeconfig

echo ""
echo "Waiting for Kubernetes API..."
for i in $(seq 1 120); do
    if curl -k -s -o /dev/null -w '%{http_code}' https://127.0.0.1:6443/version 2>/dev/null | grep -q '200\|401\|403'; then
        echo "Kubernetes API ready after ~$((i*2))s"
        break
    fi
    if [ "$i" -eq 120 ]; then
        echo "WARNING: Timed out waiting for Kubernetes API"
    fi
    sleep 2
done

# ====================================================
# Run OpenTofu to bootstrap K8s resources

# wait for kubernetes to be healthy or something

echo "Waiting for 3 nodes to be Ready..."

# Loop until 3 nodes are found with the 'Ready' status
while [ "$(kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' get nodes | grep -v NAME | grep -w "Ready" | wc -l)" -lt 3 ]; do
  echo "Nodes not ready yet... retrying in 5s"
  sleep 5
done

echo "Success: 3 nodes are Ready."
kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' wait --for=condition=ready node --all --timeout=900s

echo "Running OpenTofu..."
cd / && tofu init && tofu apply -auto-approve

kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' apply -f /manifests/static/cluster-policy.yaml
# kubectl apply -f /manifests/static/untrusted.yaml
kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' create namespace team-pyroraptor
kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' create namespace team-gigantoraptor
kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' apply -Rf /manifests/static
# kubectl create namespace trusted
kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' create secret generic -n kube-system flag --from-literal=flag=$FLAG

# argocd helm chart installs, then apply the app-of-apps.
echo "Waiting for ArgoCD Application CRD..."
for i in $(seq 1 120); do
    if kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' \
        get crd applications.argoproj.io >/dev/null 2>&1; then
        echo "ArgoCD CRDs present after ~${i}s"
        break
    fi
    sleep 2
done
kubectl --insecure-skip-tls-verify --server='https://127.0.0.1:6443' apply -f /manifests/argocd/app-of-apps.yaml

echo "Stopping router lighttpd"
sshpass -p gfdhkjshgkfjdhglkjfsdhglkjdfshglkjdfhsgkfjdshg ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    root@localhost -p 2222 'rc-service lighttpd stop; rc-update del lighttpd default; rm -f /var/www/localhost/htdocs/*.yml /talosconfig' 2>/dev/null || true

cd /app

if [ "${ENABLE_SOCKS:-false}" = "true" ]; then
    echo "ENABLE_SOCKS=true — starting SOCKS proxy on port 1080 (debug only)..."
    sshpass -p gfdhkjshgkfjdhglkjfsdhglkjdfshglkjdfhsgkfjdshg ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -D 0.0.0.0:1080 -N root@localhost -p 2222 &
else
    echo "SOCKS proxy disabled (set ENABLE_SOCKS=true to enable for debugging)."
fi

echo ""
echo "============================================"
echo "  Kubernetes cluster is ready!"
echo "============================================"
echo ""
echo "Access via SOCKS proxy (localhost:1080):"
echo "  Configure your tools to use SOCKS5 proxy at localhost:1080"
echo "  All cluster IPs (192.168.0.0/24) are reachable through it."
echo ""
echo "Examples:"
echo "  curl --socks5-hostname localhost:1080 https://192.168.0.10:6443 -k"
echo "  HTTPS_PROXY=socks5://localhost:1080 kubectl --kubeconfig=./kubeconfig get nodes"
echo "  ssh -o ProxyCommand='nc -x localhost:1080 %h %p' root@192.168.0.1"
echo ""
echo "Nodes:"
echo "  Router:          192.168.0.1   (SSH: root / lettuce)"
echo "  Control plane:   192.168.0.10"
echo "  Worker 1:        192.168.0.11"
echo "  Worker 2:        192.168.0.12"
echo ""

# ====================================================
sleep infinity
