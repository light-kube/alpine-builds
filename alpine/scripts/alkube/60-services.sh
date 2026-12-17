#!/bin/sh
# 60-services.sh — Enable boot services required by every Kubernetes node
set -euo pipefail

echo ">>> [60-services] Enabling boot services..."

# -----------------------------------------------------------------------
# Core services — common to every node role (control-plane & worker)
# -----------------------------------------------------------------------

# cgroups must be mounted before containerd/kubelet can start
rc-update add cgroups boot

# Networking must be up before any k8s service
rc-update add networking boot

# Container runtime
rc-update add containerd default

# kubelet — registers the node with the API server
rc-update add kubelet default

# -----------------------------------------------------------------------
# Create /etc/kubernetes directory for cluster provisioning CLI to use
# -----------------------------------------------------------------------
mkdir -p /etc/kubernetes

echo ">>> [60-services] Boot services enabled:"
echo "    boot:    cgroups, networking"
echo "    default: containerd, kubelet"
echo ">>> [60-services] Complete."
