#!/bin/sh
# 30-services.sh — Enable boot services required by the DNS server
set -euo pipefail

echo ">>> [30-services] Enabling boot services..."

# -----------------------------------------------------------------------
# 1. Core services
# -----------------------------------------------------------------------

# Networking must be up before named can bind to interfaces
rc-update add networking boot

# BIND9 (named) — start on default runlevel
rc-update add named default

# -----------------------------------------------------------------------
# 2. Create runtime directory for named PID file
# -----------------------------------------------------------------------
mkdir -p /run/named
chown named:named /run/named

# Ensure the directory is recreated on every boot (tmpfs)
cat > /etc/local.d/named-rundir.start << 'EOF'
#!/bin/sh
# Ensure /run/named exists after boot (it lives on tmpfs)
mkdir -p /run/named
chown named:named /run/named
EOF
chmod +x /etc/local.d/named-rundir.start

# Enable the local service to run scripts in /etc/local.d/
rc-update add local default

# -----------------------------------------------------------------------
# 3. Logrotate for BIND9 logs (if logrotate is available)
# -----------------------------------------------------------------------
if command -v logrotate >/dev/null 2>&1; then
    cat > /etc/logrotate.d/named << 'LOGROTATE_EOF'
/var/log/named/*.log {
    weekly
    rotate 12
    compress
    delaycompress
    missingok
    notifempty
    create 0640 named named
    postrotate
        /usr/sbin/rndc reconfig >/dev/null 2>&1 || true
    endscript
}
LOGROTATE_EOF
    echo "    logrotate: configured"
fi

# -----------------------------------------------------------------------
# 4. Summary
# -----------------------------------------------------------------------
echo ">>> [30-services] Boot services enabled:"
echo "    boot:    networking"
echo "    default: named, local"
echo ">>> [30-services] Complete."
