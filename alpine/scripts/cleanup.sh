#!/bin/sh
# cleanup.sh — Post-installation cleanup and image preparation for export
# Runs last: strips build-time artifacts so every clone boots as a fresh node.
set -euo pipefail

echo ">>> [cleanup] Starting post-installation cleanup..."

# -----------------------------------------------------------------------
# 1. Package cache — remove downloaded .apk files
# -----------------------------------------------------------------------
echo ">>> [cleanup] Clearing apk cache..."
apk cache clean 2>/dev/null || true
rm -rf /var/cache/apk/*

# -----------------------------------------------------------------------
# 2. SSH host keys — must be regenerated on first boot
#    Each instance needs a unique key pair; baked-in keys are a security risk.
# -----------------------------------------------------------------------
echo ">>> [cleanup] Removing SSH host keys (will regenerate on first boot)..."
rm -f /etc/ssh/ssh_host_*

# Ensure sshd service regenerates keys at next start (Alpine default behavior)
# The sshd init script calls ssh-keygen if the keys are missing.

# -----------------------------------------------------------------------
# 3. Machine ID — force regeneration so each clone is unique
# -----------------------------------------------------------------------
echo ">>> [cleanup] Resetting machine-id..."
if [ -f /etc/machine-id ]; then
    truncate -s 0 /etc/machine-id
fi
rm -f /var/lib/dbus/machine-id

# -----------------------------------------------------------------------
# 4. DHCP leases — each instance should request a fresh lease
# -----------------------------------------------------------------------
echo ">>> [cleanup] Removing DHCP lease files..."
rm -f /var/lib/dhcp/*
rm -f /var/lib/dhcpcd/*

# -----------------------------------------------------------------------
# 5. Temporary files
# -----------------------------------------------------------------------
echo ">>> [cleanup] Clearing temporary files..."
rm -rf /tmp/* /var/tmp/*

# -----------------------------------------------------------------------
# 6. Log files — truncate rather than delete so logrotate configs remain valid
# -----------------------------------------------------------------------
echo ">>> [cleanup] Truncating log files..."
find /var/log -type f -name "*.log" -exec truncate -s 0 {} \;
find /var/log -type f -name "*.log.*" -delete
truncate -s 0 /var/log/messages 2>/dev/null || true
truncate -s 0 /var/log/wtmp 2>/dev/null || true
truncate -s 0 /var/log/lastlog 2>/dev/null || true
truncate -s 0 /var/log/dmesg 2>/dev/null || true

# -----------------------------------------------------------------------
# 7. Shell history — remove any commands recorded during provisioning
# -----------------------------------------------------------------------
echo ">>> [cleanup] Clearing shell history..."
rm -f /root/.ash_history /root/.bash_history
rm -f /root/.wget-hsts
unset HISTFILE 2>/dev/null || true

# -----------------------------------------------------------------------
# 8. Packer build artifacts — clean authorized keys and temp scripts
# -----------------------------------------------------------------------
echo ">>> [cleanup] Removing Packer build artifacts..."
rm -f /root/.ssh/authorized_keys
# Packer uploads scripts to /tmp; ensure nothing lingers
find /tmp -maxdepth 1 -name "script_*.sh" -delete 2>/dev/null || true

# -----------------------------------------------------------------------
# 8a. Lock down root SSH — remove the build-time override
#     00-setup-user.sh placed 10-hardening.conf (PermitRootLogin no);
#     the boot_command added 99-packer.conf (PermitRootLogin yes) to let
#     Packer connect. Remove 99-packer.conf so only the hardened config
#     remains and root SSH is disabled in the exported image.
# -----------------------------------------------------------------------
echo ">>> [cleanup] Removing Packer SSH override (locking down root login)..."
rm -f /etc/ssh/sshd_config.d/99-packer.conf

# Also clear shell history for the admin user (if present)
for UHOME in /home/*; do
    [ -d "${UHOME}" ] || continue
    rm -f "${UHOME}/.ash_history" "${UHOME}/.bash_history"
    rm -f "${UHOME}/.wget-hsts"
done

# -----------------------------------------------------------------------
# 9. Zero free space — improves OVA/VMDK compression significantly
# -----------------------------------------------------------------------
echo ">>> [cleanup] Zeroing free disk space for better compression..."
dd if=/dev/zero of=/EMPTY bs=1M 2>/dev/null || true
rm -f /EMPTY

# -----------------------------------------------------------------------
# 10. Sync and drop caches
# -----------------------------------------------------------------------
echo ">>> [cleanup] Syncing filesystem..."
sync

echo ">>> [cleanup] Cleanup complete — image is ready for export."
