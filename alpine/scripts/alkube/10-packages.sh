#!/bin/sh
# 10-packages.sh — Install all required packages for Kubernetes dual-stack on Alpine Linux
set -euo pipefail

echo ">>> [10-packages] Installing required packages..."

# Get the first real (uncommented, http/https) mirror URL from repositories
MIRROR=$(grep -m1 '^https\?://' /etc/apk/repositories | sed 's|/[^/]*/[^/]*$||')

# Enable community repository (should already be enabled via setup-alpine, but ensure it)
if ! grep -q '/community$' /etc/apk/repositories 2>/dev/null; then
    echo "${MIRROR}/v$(cut -d. -f1,2 < /etc/alpine-release)/community" >> /etc/apk/repositories
fi

# Enable edge/testing for latest k8s packages if needed
if ! grep -q 'edge/testing' /etc/apk/repositories 2>/dev/null; then
    echo "@testing ${MIRROR}/edge/testing" >> /etc/apk/repositories
fi

apk update

# --- Container runtime ---
apk add \
    containerd \
    containerd-ctr

# --- Kubernetes components ---
apk add \
    kubelet \
    kubeadm \
    kubectl

# --- CNI base plugins (loopback, portmap, bandwidth — required by all CNI providers) ---
# Calico installs its own calico + calico-ipam binaries via its DaemonSet;
# the base plugins from this package are still needed.
apk add \
    cni-plugins

# --- Networking utilities ---
apk add \
    iptables \
    ip6tables \
    iproute2 \
    ethtool \
    socat \
    conntrack-tools

# --- System utilities ---
apk add \
    uuidgen \
    nfs-utils \
    util-linux \
    curl \
    vim \
    bash \
    openrc

# --- Optional: crictl for debugging ---
apk add \
    cri-tools

# --- Calico CLI (calicoctl) ---
# Used to manage Calico IP pools, BGP config, network policies, and diagnostics.
# Detect architecture for the correct binary
ARCH=$(uname -m)
case "${ARCH}" in
    x86_64)  CALICO_ARCH="amd64" ;;
    aarch64) CALICO_ARCH="arm64" ;;
    armv7l)  CALICO_ARCH="armv7" ;;
    *)       echo "WARNING: Unsupported arch ${ARCH} for calicoctl"; CALICO_ARCH="" ;;
esac

CALICO_VERSION="v3.33.1"
if [ -n "${CALICO_ARCH}" ]; then
    echo ">>> [10-packages] Installing calicoctl ${CALICO_VERSION} (${CALICO_ARCH})..."
    curl -fsSL -o /usr/local/bin/calicoctl \
        "https://github.com/projectcalico/calico/releases/download/${CALICO_VERSION}/calicoctl-linux-${CALICO_ARCH}"
    chmod +x /usr/local/bin/calicoctl
    echo ">>> [10-packages] calicoctl installed at /usr/local/bin/calicoctl"
fi

echo ">>> [10-packages] Package installation complete."
