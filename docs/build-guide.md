# Build Guide

Step-by-step instructions for building the Alpine Linux VM images.

---

## Prerequisites

1. **Packer** ~> 1.16 — [Install guide](https://developer.hashicorp.com/packer/install)
2. **VirtualBox** 7.x with ARM64 support — [Download](https://www.virtualbox.org/wiki/Downloads)
3. **Bash** 4+
4. An **Alpine ISO** placed in `alpine/<version>/iso/` or downloadable by Packer from the URL in the variables file.

---

## Environment Setup

Export the required secrets before building:

```bash
export ALPINE_ROOT_PASSWORD="<strong-password>"
export VM_PASSWORD="<strong-password>"
```

| Variable | Used By | Purpose |
|----------|---------|---------|
| `ALPINE_ROOT_PASSWORD` | Packer SSH communicator, `setup-alpine` | Root password during build |
| `VM_PASSWORD` | `00-setup-user.sh` provisioner | Non-root admin user password |

> ⚠️ These are **sensitive** — do not commit them to version control.

---

## Build All Images

```bash
./deploy.sh alpine 3.25.1
```

**What happens:**

1. `deploy.sh` changes into the `alpine/` directory.
2. Runs `packer init .` to download the VirtualBox plugin.
3. Calls `alpine/deploy.sh 3.25.1` which:
   - Locates `3.25.1/variable.pkrvars.hcl`
   - Runs `packer validate`
   - Runs `packer build` for all three sources in parallel

---

## Build a Single Image

```bash
cd alpine
packer init .
packer build -force \
  -var-file=3.25.1/variable.pkrvars.hcl \
  -only="alpine-build.virtualbox-iso.alkube" \
  .
```

Valid `-only` targets:

| Target | Image |
|--------|-------|
| `alpine-build.virtualbox-iso.alkube` | Kubernetes node |
| `alpine-build.virtualbox-iso.dns` | BIND9 DNS server |
| `alpine-build.virtualbox-iso.envoy` | Envoy gateway / LB |

---

## Build Output

Artifacts are written to `alpine/output/`:

```
alpine/output/
├── alkube-1.0.0-aarch64.ova
├── dns-1.0.0-aarch64.ova
└── envoy-1.0.0-aarch64.ova
```

A `.sha256` checksum file is generated alongside each OVA.

---

## Build Logs

Packer logs are written to `alpine/log/` with timestamped filenames:

```
alpine/log/build-1734567890.log
```

Both `log/` and `output/` are gitignored.

---

## Build Flow Diagram

```mermaid
flowchart TD
    A["<b>./deploy.sh alpine 3.25.1</b>"]:::cmd --> B["cd alpine/"]:::step
    B --> C["<b>packer init .</b><br/><sub>Download VirtualBox plugin</sub>"]:::step
    C --> D["<b>alpine/deploy.sh 3.25.1</b>"]:::cmd

    D --> E["Locate variable file<br/><sub>3.25.1/variable.pkrvars.hcl</sub>"]:::step
    E --> F["<b>packer validate</b><br/><sub>Syntax &amp; reference check</sub>"]:::step
    F --> G["<b>packer build</b><br/><sub>Parallel build of all 3 sources</sub>"]:::step

    G --> H["Boot Alpine ISO<br/><sub>VirtualBox VM · EFI · ARM64</sub>"]:::vm
    H --> I["Serve answerfile<br/><sub>Packer HTTP server</sub>"]:::vm
    I --> J["Run setup-alpine<br/><sub>Automated install to disk</sub>"]:::vm
    J --> K["Reboot into<br/>installed system"]:::vm
    K --> L["SSH in &amp; run<br/>provisioner scripts"]:::vm
    L --> M["Export .ova<br/><sub>+ SHA-256 checksum</sub>"]:::out

    classDef cmd fill:#dbeafe,stroke:#3b82f6,color:#1e3a5f
    classDef step fill:#f3f4f6,stroke:#9ca3af,color:#374151
    classDef vm fill:#ede9fe,stroke:#8b5cf6,color:#4c1d95
    classDef out fill:#d1fae5,stroke:#10b981,color:#064e3b
```

### VM Boot Sequence Detail

```mermaid
sequenceDiagram
    participant P as Packer
    participant VB as VirtualBox VM
    participant ISO as Alpine Live CD
    participant HTTP as Packer HTTP Server

    P->>VB: Create VM (ARM64, EFI, virtio)
    P->>VB: Attach Alpine ISO
    P->>VB: Start VM
    VB->>ISO: Boot live environment
    P->>VB: Type boot_command (keystrokes)
    VB->>ISO: Login as root
    ISO->>HTTP: Download answerfile
    HTTP-->>ISO: answerfile.pkrtpl (rendered)
    ISO->>ISO: setup-alpine -f answerfile
    ISO->>ISO: Set root password
    ISO->>ISO: Install to /dev/sda (sys mode)
    ISO->>VB: Eject ISO (EFI workaround)
    VB->>VB: Reboot from disk
    P->>VB: SSH connect (root)
    P->>VB: Run init.sh
    P->>VB: Run role-specific scripts
    P->>VB: Run cleanup.sh
    P->>VB: Shutdown
    P->>P: Export OVA + manifest
```

---

## Customization

### Headless Mode

By default builds run with the VirtualBox GUI visible (useful for debugging).
To run headless:

```bash
packer build -force \
  -var headless=true \
  -var-file=3.25.1/variable.pkrvars.hcl \
  .
```

Or edit `variables.auto.pkrvars.hcl`:

```hcl
headless = true
```

### VM Resources

Override at build time:

```bash
packer build -force \
  -var cpus=2 \
  -var memory=1024 \
  -var disk_size=2048 \
  -var-file=3.25.1/variable.pkrvars.hcl \
  .
```

### Build a Subset

Pass extra flags through `deploy.sh`:

```bash
./deploy.sh alpine 3.25.1 -only="alpine-build.virtualbox-iso.dns"
```

---

## Troubleshooting

### "Variable not found" / "Version not found"

The version directory (e.g., `3.25.1/`) must exist under `alpine/` and contain `variable.pkrvars.hcl`.

### SSH Timeout

If Packer times out waiting for SSH:

- Verify the ISO booted correctly (run with `headless = false`)
- Check that `ALPINE_ROOT_PASSWORD` matches what `setup-alpine` was given
- Increase `ssh_timeout` (default: `5m`)

### VirtualBox ARM64 Issues

- Ensure VirtualBox is built for ARM64 (Apple Silicon native, not Rosetta)
- EFI firmware must be available — Packer uses `firmware = "efi"`
- If the VM hangs at boot, the ISO eject workaround in the boot_command handles a known ARM firmware bug

### "Plugin not found"

Run `packer init .` inside the `alpine/` directory to download the VirtualBox plugin.

### Build Already Exists

Use `-force` to overwrite a previous build, or delete the `output/` directory manually.
