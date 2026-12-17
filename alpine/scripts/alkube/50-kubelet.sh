#!/bin/sh
# 50-kubelet.sh — Base kubelet configuration common to all nodes
set -euo pipefail

echo ">>> [50-kubelet] Configuring kubelet defaults..."

# -----------------------------------------------------------------------
# kubelet environment file — Alpine's init script sources /etc/conf.d/kubelet
#
# Only the CRI socket and cgroup driver are set here. Cluster-specific
# flags (--node-ip, --config, --cluster-dns, etc.) will be injected by
# the cluster provisioning CLI at init/join time.
# -----------------------------------------------------------------------
mkdir -p /etc/conf.d

cat > /etc/conf.d/kubelet <<'EOF'
# Base kubelet arguments for Alpine Linux (OpenRC + cgroupfs)
# Cluster-specific args are added at cluster init/join time.
KUBELET_ARGS="--container-runtime-endpoint=unix:///run/containerd/containerd.sock --cgroup-driver=cgroupfs"
EOF

# Create kubelet working directory
mkdir -p /var/lib/kubelet

echo ">>> [50-kubelet] kubelet base configuration complete."
