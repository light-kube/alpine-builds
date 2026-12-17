#!/bin/sh
# 30-containerd.sh — Configure containerd as the CRI runtime for Kubernetes
set -euo pipefail

echo ">>> [30-containerd] Configuring containerd..."

# Create config directory
mkdir -p /etc/containerd

# Generate default config and patch it for Kubernetes
containerd config default > /etc/containerd/config.toml

# Enable SystemdCgroup (required for kubelet cgroup driver = systemd)
# Alpine uses OpenRC, but kubelet still expects the cgroup driver to match.
# For cgroupv2 (default on modern Alpine), use SystemdCgroup = true if
# running systemd; otherwise the native cgroupfs driver is correct.
# We configure for cgroupfs which is the Alpine/OpenRC standard.
sed -i 's/SystemdCgroup = false/SystemdCgroup = false/' /etc/containerd/config.toml

# Set the correct path for the CNI binaries on Alpine
sed -i 's|opt/cni/bin|usr/libexec/cni|' /etc/containerd/config.toml

# Set sandbox (pause) image — use a version compatible with the installed k8s
# kubeadm will pull the right one, but containerd needs a default
PAUSE_IMAGE="registry.k8s.io/pause:3.10"
sed -i "s|sandbox_image = .*|sandbox_image = \"${PAUSE_IMAGE}\"|" /etc/containerd/config.toml

echo ">>> [30-containerd] containerd configuration complete."
