#!/bin/sh
# 20-kernel.sh — Load required kernel modules and configure sysctl for Kubernetes dual-stack
set -euo pipefail

echo ">>> [20-kernel] Configuring kernel modules and sysctl parameters..."

# -----------------------------------------------------------------------
# Kernel modules required by Kubernetes and container networking
# -----------------------------------------------------------------------
cat > /etc/modules-load.d/k8s.conf <<EOF
# Required by container overlay filesystem
overlay
# Required by bridge networking and iptables rules
br_netfilter
# Required for VXLAN-based CNI plugins (Flannel, Calico)
vxlan
# Required for conntrack sysctl tuning (nf_conntrack_max)
nf_conntrack
EOF

# Load modules immediately so the rest of the provisioning can use them
modprobe overlay
modprobe br_netfilter
modprobe vxlan || true       # vxlan may not be built-in on all kernels
modprobe nf_conntrack || true

# -----------------------------------------------------------------------
# Sysctl parameters for Kubernetes + dual-stack (IPv4 + IPv6)
# -----------------------------------------------------------------------
cat > /etc/sysctl.d/99-k8s.conf <<EOF
# --- IPv4 forwarding (required for pod-to-pod traffic) ---
net.ipv4.ip_forward = 1

# --- IPv6 forwarding (required for dual-stack) ---
net.ipv6.conf.all.forwarding = 1
net.ipv6.conf.default.forwarding = 1

# --- Bridge traffic visible to iptables/ip6tables (required by kube-proxy) ---
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1

# --- Disable IPv6 router advertisements on all interfaces ---
# Kubernetes manages addressing; RA from the host can conflict.
net.ipv6.conf.all.accept_ra = 0
net.ipv6.conf.default.accept_ra = 0

# --- Increase conntrack table for large clusters ---
net.netfilter.nf_conntrack_max = 131072

# --- Recommended: increase inotify limits for large workloads ---
fs.inotify.max_user_watches  = 524288
fs.inotify.max_user_instances = 8192
EOF

# Apply sysctl settings now (BusyBox sysctl lacks --system; load each .conf explicitly)
for f in /etc/sysctl.d/*.conf; do
    sysctl -p "$f"
done

echo ">>> [20-kernel] Kernel configuration complete."
