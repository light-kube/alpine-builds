#!/bin/sh
# 25-gateway-tuning.sh — Kernel and network tuning for dedicated Envoy Gateway nodes
#
# Runs AFTER alkube/20-kernel.sh. Overrides and extends the base k8s sysctl
# values with settings optimised for high-throughput reverse-proxy workloads.
#
# What this tunes:
#   - Connection tracking (more concurrent connections)
#   - File descriptors  (each proxied request = 2 FDs: client + upstream)
#   - TCP stack          (backlog, buffers, TIME_WAIT recycling)
#   - Ephemeral ports    (more outgoing connections to upstream services)
#   - ARP cache          (larger clusters, more peer IPs)
set -euo pipefail

echo ">>> [25-gateway-tuning] Applying Envoy Gateway node optimisations..."

# -----------------------------------------------------------------------
# 1. Additional kernel modules for high-connection proxy workloads
#
#    Alpine's -virt kernel uses nftables (nf_tables) and may not ship
#    the legacy ip_tables module. Load what's available; nftables
#    provides the same hashlimit/rate-limiting via nft rules.
# -----------------------------------------------------------------------
cat > /etc/modules-load.d/gateway.conf <<EOF
# nf_conntrack — connection tracking (may already be loaded from k8s.conf)
nf_conntrack
# nf_tables — nftables backend (Alpine -virt kernel default)
nf_tables
EOF

modprobe nf_conntrack || true
modprobe nf_tables    || true

# -----------------------------------------------------------------------
# 2. Sysctl overrides for gateway/proxy workloads
#
#    File is named 99-gateway.conf so it loads AFTER 99-k8s.conf and
#    overrides any overlapping keys (sysctl last-write-wins).
# -----------------------------------------------------------------------
cat > /etc/sysctl.d/99-gateway.conf <<EOF
# ===========================================================================
# Gateway Node Tuning — Envoy reverse-proxy optimisations
# Overrides values from 99-k8s.conf where higher limits are needed.
# ===========================================================================

# --- Connection tracking ---------------------------------------------------
# Envoy proxies every request (client→envoy + envoy→upstream = 2 conntrack
# entries per request). The base k8s value (131072) is too low for a
# dedicated gateway handling thousands of concurrent connections.
net.netfilter.nf_conntrack_max = 1048576
# Hash table buckets = conntrack_max / 4 (kernel default ratio)
net.netfilter.nf_conntrack_buckets = 262144
# Faster cleanup of idle tracked connections
net.netfilter.nf_conntrack_tcp_timeout_time_wait = 30
net.netfilter.nf_conntrack_tcp_timeout_fin_wait = 30
net.netfilter.nf_conntrack_tcp_timeout_close_wait = 15
net.netfilter.nf_conntrack_tcp_timeout_established = 600

# --- File descriptors ------------------------------------------------------
# Each proxied connection uses ~2 FDs. With 50k concurrent connections,
# that's 100k FDs for Envoy alone, plus system overhead.
fs.file-max = 1048576
fs.nr_open  = 1048576

# --- TCP listen backlog ----------------------------------------------------
# Burst of incoming connections (SYN flood, traffic spike). Default 128
# is far too low for a public-facing gateway.
net.core.somaxconn = 65535
net.ipv4.tcp_max_syn_backlog = 65535

# --- TCP buffer sizes (throughput) -----------------------------------------
# Larger buffers allow higher throughput per connection.
# Format: min  default  max (bytes)
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216
net.core.rmem_default = 262144
net.core.wmem_default = 262144
net.ipv4.tcp_rmem = 4096 262144 16777216
net.ipv4.tcp_wmem = 4096 262144 16777216

# --- TCP connection recycling ---------------------------------------------
# Proxies create many short-lived upstream connections. Without reuse,
# TIME_WAIT sockets exhaust the ephemeral port range.
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 15

# --- Ephemeral port range -------------------------------------------------
# More ports = more concurrent outgoing connections to upstream services.
# Default 32768-60999 gives ~28k ports; this gives ~64k.
net.ipv4.ip_local_port_range = 1024 65535

# --- Network queue / backlog -----------------------------------------------
# Incoming packet backlog before the kernel processes them.
net.core.netdev_max_backlog = 65535
# Budget for NAPI polling (packets processed per softirq cycle)
net.core.netdev_budget = 600
net.core.netdev_budget_usecs = 20000

# --- TCP keepalive (detect dead upstream connections faster) ----------------
net.ipv4.tcp_keepalive_time = 60
net.ipv4.tcp_keepalive_intvl = 10
net.ipv4.tcp_keepalive_probes = 6

# --- ARP cache (for large clusters with many peer IPs) --------------------
net.ipv4.neigh.default.gc_thresh1 = 4096
net.ipv4.neigh.default.gc_thresh2 = 8192
net.ipv4.neigh.default.gc_thresh3 = 16384

# --- IPv6 equivalents (dual-stack gateway) ---------------------------------
net.ipv6.neigh.default.gc_thresh1 = 4096
net.ipv6.neigh.default.gc_thresh2 = 8192
net.ipv6.neigh.default.gc_thresh3 = 16384
EOF

# Apply gateway sysctl (some values override 99-k8s.conf — that's intentional)
sysctl -p /etc/sysctl.d/99-gateway.conf

# -----------------------------------------------------------------------
# 3. File descriptor limits for the coredns/envoy user and system-wide
#
#    Container runtimes (containerd) inherit these limits and pass them
#    to containers. Envoy pods will get these limits automatically.
# -----------------------------------------------------------------------
echo ">>> [25-gateway-tuning] Configuring file descriptor limits..."

cat > /etc/security/limits.d/gateway.conf <<EOF
# Gateway node — high FD limits for proxy workloads
# Applied to all users; Envoy containers inherit via containerd.
*    soft    nofile    1048576
*    hard    nofile    1048576
*    soft    nproc     65535
*    hard    nproc     65535
root soft    nofile    1048576
root hard    nofile    1048576
EOF

# Also set via OpenRC's default limits (Alpine doesn't use pam_limits by default)
mkdir -p /etc/conf.d
if [ -f /etc/conf.d/containerd ]; then
    # Append if not already set
    grep -q 'rc_ulimit' /etc/conf.d/containerd || \
        echo 'rc_ulimit="-n 1048576"' >> /etc/conf.d/containerd
else
    cat > /etc/conf.d/containerd <<CEOF
# Raise FD limit for containerd — Envoy pods inherit this
rc_ulimit="-n 1048576"
CEOF
fi

# -----------------------------------------------------------------------
# 4. Verify key settings applied
# -----------------------------------------------------------------------
echo ">>> [25-gateway-tuning] Verifying gateway tuning..."
echo "    conntrack_max:      $(sysctl -n net.netfilter.nf_conntrack_max)"
echo "    file-max:           $(sysctl -n fs.file-max)"
echo "    somaxconn:          $(sysctl -n net.core.somaxconn)"
echo "    tcp_tw_reuse:       $(sysctl -n net.ipv4.tcp_tw_reuse)"
echo "    local_port_range:   $(sysctl -n net.ipv4.ip_local_port_range)"
echo "    netdev_max_backlog: $(sysctl -n net.core.netdev_max_backlog)"
echo ">>> [25-gateway-tuning] Gateway tuning complete."
