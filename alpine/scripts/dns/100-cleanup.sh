#!/bin/sh
# 100-cleanup.sh — BIND9/DNS-specific cleanup before image export
# Runs after the generic cleanup.sh; ensures each clone gets a unique identity.
set -euo pipefail

echo ">>> [100-cleanup:dns] Starting DNS-specific cleanup..."

# -----------------------------------------------------------------------
# 1. RNDC key — must be unique per instance (shared keys = security risk)
#    A firstboot script regenerates it on initial start.
# -----------------------------------------------------------------------
if [ -f /etc/bind/rndc.key ]; then
    echo ">>> [100-cleanup:dns] Removing BIND9 rndc key (will regenerate on first boot)..."
    rm -f /etc/bind/rndc.key

    # Create a firstboot script to regenerate the key
    cat > /etc/local.d/named-keygen.start << 'KEYGEN_EOF'
#!/bin/sh
# Regenerate rndc key on first boot if missing
if [ ! -f /etc/bind/rndc.key ]; then
    rndc-confgen -a -A hmac-sha256 -b 256 -k rndc-key
    chown named:named /etc/bind/rndc.key
    chmod 640 /etc/bind/rndc.key
fi
# Self-remove after first run
rm -f /etc/local.d/named-keygen.start
KEYGEN_EOF
    chmod +x /etc/local.d/named-keygen.start
fi

# -----------------------------------------------------------------------
# 2. DNS cache — named stores an in-memory cache; nothing on disk
#    to clear, but remove any dump files from `rndc dumpdb`.
# -----------------------------------------------------------------------
echo ">>> [100-cleanup:dns] Removing cache dump files..."
rm -f /var/bind/cache_dump.db 2>/dev/null || true
rm -f /var/bind/named_dump.db 2>/dev/null || true
rm -f /var/bind/named_stats.txt 2>/dev/null || true

# -----------------------------------------------------------------------
# 3. Dynamic zone journals — IXFR/update journals are per-instance state
#    Zone data files are preserved; journals rebuild on the next update.
# -----------------------------------------------------------------------
echo ">>> [100-cleanup:dns] Removing dynamic zone journals..."
find /var/bind -name "*.jnl" -delete 2>/dev/null || true

# -----------------------------------------------------------------------
# 4. Secondary zone data — slaves should re-transfer from their masters
# -----------------------------------------------------------------------
echo ">>> [100-cleanup:dns] Clearing secondary zone data..."
rm -rf /var/bind/sec/*

# -----------------------------------------------------------------------
# 5. BIND9 logs — truncate so the image ships clean
#    Log files are recreated by named; truncate to keep logrotate happy.
# -----------------------------------------------------------------------
echo ">>> [100-cleanup:dns] Truncating named log files..."
if [ -d /var/log/named ]; then
    find /var/log/named -type f -name "*.log" -exec truncate -s 0 {} \;
    find /var/log/named -type f -name "*.log.*" -delete
fi

# -----------------------------------------------------------------------
# 6. Named PID file — stale PID from build-time validation
# -----------------------------------------------------------------------
rm -f /run/named/named.pid 2>/dev/null || true

echo ">>> [100-cleanup:dns] DNS cleanup complete."
