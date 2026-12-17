#!/bin/sh
# 10-packages.sh — Install BIND9 and DNS utilities on Alpine Linux
set -euo pipefail

echo ">>> [10-packages] Installing BIND9 and DNS utilities..."

# -----------------------------------------------------------------------
# 1. Enable community repository (may already be enabled via setup-alpine)
# -----------------------------------------------------------------------
# Get the first real (uncommented, http/https) mirror URL from repositories
MIRROR=$(grep -m1 '^https\?://' /etc/apk/repositories | sed 's|/[^/]*/[^/]*$||')

if ! grep -q '/community$' /etc/apk/repositories 2>/dev/null; then
    echo "${MIRROR}/v$(cut -d. -f1,2 < /etc/alpine-release)/community" >> /etc/apk/repositories
fi

apk update

# -----------------------------------------------------------------------
# 2. BIND9 — authoritative & caching DNS server
# -----------------------------------------------------------------------
apk add \
    bind \
    bind-tools \
    bind-dnssec-tools

# -----------------------------------------------------------------------
# 3. Networking and diagnostic utilities
# -----------------------------------------------------------------------
apk add \
    curl \
    vim \
    bash \
    openrc

echo ">>> [10-packages] Installed versions:"
echo "    named: $(named -v)"
echo "    dig:   $(dig -v 2>&1 | head -1)"

echo ">>> [10-packages] Package installation complete."
