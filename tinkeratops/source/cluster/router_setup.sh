#!/bin/bash
resize2fs /dev/sda

# install required packages
apk add bridge-utils bridge vim bash python3 iproute2 lighttpd curl net-tools iptables openssl dnsmasq

# cleanup
rc-update del tiny-cloud-boot boot
rc-update del tiny-cloud-early default
rc-update del tiny-cloud-main default
rc-update del tiny-cloud-final default

# ssh password access
sed -i 's/^#\s*\(PasswordAuthentication yes\)/\1/' /etc/ssh/sshd_config
sed -i '/^#\?\s*PermitRootLogin/s/.*/PermitRootLogin yes/' /etc/ssh/sshd_config
sed -i 's/^AllowTcpForwarding no/AllowTcpForwarding yes/' /etc/ssh/sshd_config

# Allow IPv4 forwarding, required for routing
echo 'net.ipv4.conf.all.forwarding=1' > /etc/sysctl.d/90-ip-forwarding.conf

# random hostname
echo "jumpbox" > /etc/hostname

# Network interfaces
cat << EOF > /etc/network/interfaces
auto lo
iface lo inet loopback

# !!!DO NOT EDIT THIS, REQUIRED FOR SSH ACCESS!!!
auto eth0
iface eth0 inet dhcp
# !!!YOU **WILL** LOCK YOURSELF OUT!!!

auto br0
iface br0 inet static
    address 192.168.0.1/24
    bridge-ports eth1 eth2 eth3
    bridge-stp 0
EOF

cat << EOF > /etc/dnsmasq.conf
dhcp-range=192.168.0.10,192.168.0.250,255.255.255.0,12h
dhcp-option=option:router,192.168.0.1
dhcp-option=option:dns-server,192.168.0.1
dhcp-authoritative
interface=br0

# Static DHCP assignments for Talos nodes
dhcp-host=52:54:00:bb:bb:02,192.168.0.10
dhcp-host=52:54:00:bb:bb:03,192.168.0.11
dhcp-host=52:54:00:bb:bb:04,192.168.0.12
EOF

# Create iptables boot script
mkdir -p /etc/local.d
cat << 'EOF' > /etc/local.d/iptables.start
#!/bin/sh

# Enable IP forwarding
echo 1 > /proc/sys/net/ipv4/ip_forward

# Make bridged (node<->node) traffic traverse iptables so we can firewall the
# intra-cluster L2 segment, not just routed traffic. Without this, worker->CP
# traffic on br0 is L2-switched and never hits the FORWARD chain.
modprobe br_netfilter 2>/dev/null || true
echo 1 > /proc/sys/net/bridge/bridge-nf-call-iptables 2>/dev/null || true

# Flush existing rules
iptables -F
iptables -t nat -F

# NAT masquerade for outbound traffic (bridge -> internet via eth0)
iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

# allow forwarding between bridge and NAT
iptables -A FORWARD -i br0 -o eth0 -j ACCEPT
iptables -A FORWARD -i eth0 -o br0 -m state --state RELATED,ESTABLISHED -j ACCEPT

# block access from worker to control-plane etcd and Talos API
iptables -A FORWARD -i br0 -o br0 -p tcp -d 192.168.0.10 --dport 2379:2380 ! -s 192.168.0.10 -j DROP
iptables -A FORWARD -i br0 -o br0 -p tcp -d 192.168.0.10 --dport 50000 -j DROP
# ---------------------------------------------------------------------------

# DNAT rules: forward incoming ports to Talos nodes on the bridge network
# Webshell (Traefik NodePort on the infra node) -> exposed as :80
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 80 -j DNAT --to-destination 192.168.0.11:30080
# Kubernetes API server -> control plane
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 6443 -j DNAT --to-destination 192.168.0.10:6443

# Talos API -> control plane
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 50000 -j DNAT --to-destination 192.168.0.10:50000

# Talos API -> worker1
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 50001 -j DNAT --to-destination 192.168.0.11:50000

# Talos API -> worker2
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 50002 -j DNAT --to-destination 192.168.0.12:50000

# Workload ports -> workers
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 8443 -j DNAT --to-destination 192.168.0.11:8443
iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 8444 -j DNAT --to-destination 192.168.0.12:8443

# Allow forwarding of DNAT'd traffic
iptables -A FORWARD -i eth0 -o br0 -j ACCEPT
EOF
chmod +x /etc/local.d/iptables.start

# Enable the local service so our iptables script runs at boot
rc-update add local default

# HTTP Service
mkdir -p /var/www/localhost/htdocs
echo "Hello from Alpine" > /var/www/localhost/htdocs/index.html
rc-update add lighttpd default
rc-update add dnsmasq default

curl -sL https://talos.dev/install | sh
