# Variables Reference

Complete reference for all Packer variables in this project.

---

## Variable Precedence

Variables are resolved in the following order (last wins):

```mermaid
flowchart LR
    A["<b>variables.pkr.hcl</b><br/><sub>Declarations &amp; defaults</sub>"]:::base
    B["<b>variables.auto.pkrvars.hcl</b><br/><sub>Common values · auto-loaded</sub>"]:::auto
    C["<b>&lt;version&gt;/variable.pkrvars.hcl</b><br/><sub>Version-specific · -var-file</sub>"]:::version
    D["<b>CLI -var flags</b><br/><sub>Build-time overrides</sub>"]:::cli
    E["<b>Environment vars</b><br/><sub>PKR_VAR_* · sensitive</sub>"]:::env

    A --> B --> C --> D --> E

    classDef base fill:#f3f4f6,stroke:#9ca3af,color:#374151
    classDef auto fill:#dbeafe,stroke:#3b82f6,color:#1e3a5f
    classDef version fill:#ede9fe,stroke:#8b5cf6,color:#4c1d95
    classDef cli fill:#ccfbf1,stroke:#14b8a6,color:#134e4a
    classDef env fill:#fef3c7,stroke:#f59e0b,color:#78350f
```

> Later sources override earlier ones. Environment variables (`PKR_VAR_*`) have the **highest** precedence.

---

## VM Hardware

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `vm_name` | `string` | — | VM display name in VirtualBox |
| `guest_os_type` | `string` | `"Other_arm64"` | VirtualBox guest OS type identifier |
| `chipset` | `string` | `"armv8virtual"` | Virtual chipset (ARM64 EFI) |
| `firmware` | `string` | `"efi"` | Firmware type (EFI for ARM64) |
| `cpus` | `number` | `1` | Virtual CPUs |
| `memory` | `number` | `512` | RAM in MB |
| `disk_size` | `number` | `1024` | Disk size in MB |
| `hard_drive_interface` | `string` | `"virtio"` | Disk controller type |
| `iso_interface` | `string` | — | CD/DVD controller type |
| `nic_type` | `string` | `"82540EM"` | Virtual NIC model |
| `gfx_controller` | `string` | `"vmsvga"` | Graphics controller |
| `gfx_vram_size` | `number` | `128` | Video RAM in MB |
| `usb_controller` | `string` | `"xhci"` | USB controller type |
| `keyboard` | `string` | — | Keyboard interface type |
| `mouse` | `string` | — | Mouse interface type |

---

## ISO & Boot

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `iso_file` | `string` | — | ISO filename (e.g. `alpine-virt-3.25.1-aarch64.iso`) |
| `iso_path_external` | `string` | — | Download URL for the ISO |
| `iso_checksum` | `string` | — | `sha256:...` checksum of the ISO |
| `boot_wait` | `string` | — | Delay before typing boot commands |

---

## Build Settings

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `headless` | `bool` | `false` | Run build without VirtualBox GUI |
| `communicator` | `string` | `"ssh"` | Packer communicator type |
| `ssh_timeout` | `string` | `"5m"` | Timeout waiting for SSH availability |

---

## Credentials (Sensitive)

| Variable | Type | Source | Description |
|----------|------|--------|-------------|
| `ssh_username` | `string` | — | SSH user for Packer to connect (usually `root`) |
| `ssh_password` | `string` | `env.ALPINE_ROOT_PASSWORD` | SSH password for build |
| `sa_root_password` | `string` | `env.ALPINE_ROOT_PASSWORD` | Root password set by `setup-alpine` |
| `vm_username` | `string` | `"alkube"` | Non-root admin user created in the image |
| `vm_password` | `string` | `env.VM_PASSWORD` | Password for the admin user |

> All password variables are marked `sensitive` — Packer redacts them from logs.

---

## Artifact Output

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `output_directory` | `string` | — | Base output path for OVA files |
| `artifact_name` | `string` | — | OVA filename prefix |
| `artifact_version` | `string` | `"1.0.0"` | Version tag in the OVA filename |
| `artifact_arch` | `string` | — | Architecture tag (e.g. `aarch64`) |

---

## Alpine setup-alpine Answerfile Options

These variables are injected into the answerfile template (`cd/answerfile.pkrtpl`)
to configure Alpine's automated installer:

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `sa_keymap` | `string` | `"us"` | Keyboard layout |
| `sa_hostname` | `string` | — | Hostname set during install |
| `sa_device_manager` | `string` | `"mdev"` | Device manager (mdev / udev) |
| `sa_timezone` | `string` | `"UTC"` | Timezone |
| `sa_proxy` | `string` | — | HTTP proxy (or `none`) |
| `sa_apk_mirror` | `string` | — | APK mirror URL |
| `sa_ssh_server` | `string` | `"openssh"` | SSH server package |
| `sa_ntp` | `string` | `"chrony"` | NTP client package |
| `sa_disk_mode` | `string` | — | Disk install mode (e.g. `sys`) |
| `sa_root_password` | `string` | `env.ALPINE_ROOT_PASSWORD` | Root password for `setup-alpine` |

---

## Variable Files

| File | Scope | Auto-loaded |
|------|-------|-------------|
| `variables.pkr.hcl` | Declarations (all variables) | ✅ (always) |
| `variables.auto.pkrvars.hcl` | Common defaults | ✅ (auto) |
| `<version>/variable.pkrvars.hcl` | Version-specific overrides | ❌ (passed via `-var-file`) |

---

## Overriding at Build Time

Variables can be overridden on the command line:

```bash
packer build -force \
  -var cpus=2 \
  -var memory=2048 \
  -var headless=true \
  -var-file=3.25.1/variable.pkrvars.hcl \
  .
```

Or via environment variables (for sensitive values):

```bash
export PKR_VAR_ssh_password="new-password"
packer build ...
```
