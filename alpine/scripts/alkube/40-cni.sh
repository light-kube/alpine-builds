#!/bin/sh
# 40-cni.sh — Prepare CNI directories and loopback plugin
set -euo pipefail

echo ">>> [40-cni] Preparing CNI directories..."

# -----------------------------------------------------------------------
# CNI configuration & binary directories
# -----------------------------------------------------------------------
CNI_CONF_DIR="/etc/cni/net.d"
CNI_BIN_DIR="/usr/libexec/cni"
mkdir -p "${CNI_CONF_DIR}"

# -----------------------------------------------------------------------
# Loopback CNI — required for every pod's lo interface
# This must be present regardless of which CNI provider (Calico, Cilium,
# Flannel, etc.) is deployed later by the cluster provisioning CLI.
# -----------------------------------------------------------------------
cat > "${CNI_CONF_DIR}/99-loopback.conf" <<'EOF'
{
    "cniVersion": "1.0.0",
    "name": "lo",
    "type": "loopback"
}
EOF

# Verify base CNI binaries are present from cni-plugins package
if [ ! -d "${CNI_BIN_DIR}" ]; then
    echo "ERROR: CNI binary directory ${CNI_BIN_DIR} not found!"
    echo "       Ensure cni-plugins package is installed."
    exit 1
fi

echo ">>> [40-cni] Base CNI binaries at ${CNI_BIN_DIR}:"
ls "${CNI_BIN_DIR}/"
echo ">>> [40-cni] CNI directory preparation complete."
