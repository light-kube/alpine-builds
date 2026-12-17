#!/bin/sh
# 00-setup-user.sh — Create a non-root admin user with doas (sudo) access
# Runs first on every build variant.
#
# Expects environment variables (set by Packer provisioner):
#   VM_USERNAME  — login name
#   VM_PASSWORD  — initial password
set -euo pipefail

USERNAME="${VM_USERNAME}"
PASSWORD="${VM_PASSWORD}"

echo ">>> [00-setup-user] Creating user '${USERNAME}'..."

# -----------------------------------------------------------------------
# 1. Install doas — lightweight privilege escalation for Alpine
# -----------------------------------------------------------------------
echo ">>> [00-setup-user] Installing doas..."
apk add --no-cache doas

# -----------------------------------------------------------------------
# 2. Create user with home directory and default shell
# -----------------------------------------------------------------------
if id "${USERNAME}" >/dev/null 2>&1; then
    echo ">>> [00-setup-user] User '${USERNAME}' already exists — skipping adduser."
else
    adduser -D -s /bin/sh -G wheel "${USERNAME}"
    echo ">>> [00-setup-user] User '${USERNAME}' created."
fi

# Add to supplementary groups
addgroup "${USERNAME}" wheel 2>/dev/null || true

# -----------------------------------------------------------------------
# 3. Set password
# -----------------------------------------------------------------------
echo ">>> [00-setup-user] Setting password for '${USERNAME}'..."
echo "${USERNAME}:${PASSWORD}" | chpasswd

# -----------------------------------------------------------------------
# 4. Configure doas — allow wheel group to run commands as root
# -----------------------------------------------------------------------
echo ">>> [00-setup-user] Configuring doas for wheel group..."
mkdir -p /etc/doas.d

cat > /etc/doas.d/wheel.conf << 'EOF'
# Allow members of the wheel group to execute commands as root
permit persist :wheel
EOF

chmod 600 /etc/doas.d/wheel.conf

# Validate doas configuration
doas -C /etc/doas.d/wheel.conf && echo "    doas config: OK" || {
    echo "ERROR: doas configuration is invalid!"
    exit 1
}

# -----------------------------------------------------------------------
# 5. Set up SSH directory for the user
# -----------------------------------------------------------------------
echo ">>> [00-setup-user] Setting up SSH directory for '${USERNAME}'..."
USER_HOME="/home/${USERNAME}"
mkdir -p "${USER_HOME}/.ssh"
chmod 700 "${USER_HOME}/.ssh"
touch "${USER_HOME}/.ssh/authorized_keys"
chmod 600 "${USER_HOME}/.ssh/authorized_keys"
chown -R "${USERNAME}:wheel" "${USER_HOME}/.ssh"

# -----------------------------------------------------------------------
# 6. Harden SSH — disable root login (Packer uses root during build;
#    the cleanup script finalises this by removing the override)
#
#    During the build, 99-packer.conf still has PermitRootLogin=yes,
#    so Packer can keep connecting. The cleanup script removes that file.
# -----------------------------------------------------------------------
echo ">>> [00-setup-user] Preparing SSH hardening for post-build..."
mkdir -p /etc/ssh/sshd_config.d

cat > /etc/ssh/sshd_config.d/10-hardening.conf << EOF
# Disable root login — use '${USERNAME}' + doas instead
PermitRootLogin no

# Disable empty passwords
PermitEmptyPasswords no

# Allow password auth (key-based is preferred; disable after deploying keys)
PasswordAuthentication yes
EOF

echo ">>> [00-setup-user] User '${USERNAME}' is ready."
echo "    Home:   ${USER_HOME}"
echo "    Groups: wheel"
echo "    Doas:   permit persist :wheel"
echo ">>> [00-setup-user] Complete."
