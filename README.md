# Packer — Alpine Linux VM Images

Build reproducible, minimal **Alpine Linux** virtual-machine images with [HashiCorp Packer](https://www.packer.io/).
Each image ships as a VirtualBox `.ova` for **ARM64 (aarch64)** and is purpose-built for one role:

| Image | Role | Key Software |
|-------|------|-------------|
| **alkube** | Kubernetes node | containerd, kubelet, kubeadm, kubectl, CNI plugins, calicoctl |
| **dns** | DNS server | BIND 9 with DNSSEC, security hardening, forwarding & zone templates |
| **envoy** | Envoy gateway / LB | Everything in *alkube* + aggressive kernel & network tuning |

> **Target platform:** Apple Silicon Macs or other ARM64 hosts running VirtualBox with EFI firmware.

---

## Quick Start

```bash
# 1. Set required environment variables
export ALPINE_ROOT_PASSWORD="<root-password>"
export VM_PASSWORD="<non-root-user-password>"

# 2. Build all three images for Alpine 3.25.1
./deploy.sh alpine 3.25.1
```

The resulting `.ova` files are written to `alpine/output/`.

---

## Repository Layout

```
.
├── deploy.sh                 # Top-level build orchestrator
├── alpine/
│   ├── builds.pkr.hcl        # Build definitions (3 targets)
│   ├── sources.pkr.hcl       # VirtualBox-ISO source blocks
│   ├── variables.pkr.hcl     # Variable declarations
│   ├── variables.auto.pkrvars.hcl  # Common variable values
│   ├── locals.pkr.hcl        # Computed locals (timestamp, HTTP content)
│   ├── versions.pkr.hcl      # Packer & plugin version constraints
│   ├── deploy.sh              # OS-level build script
│   ├── 3.25.1/               # Version-specific config
│   │   ├── variable.pkrvars.hcl   # ISO path, checksums, answerfile opts
│   │   └── cd/
│   │       └── answerfile.pkrtpl  # setup-alpine answerfile template
│   └── scripts/              # Provisioner shell scripts
│       ├── init.sh            # Shared: APK update & upgrade
│       ├── cleanup.sh         # Shared: post-build cleanup
│       ├── alkube/            # Kubernetes provisioning (8 scripts)
│       ├── dns/               # BIND9 provisioning (5 scripts)
│       └── envoy/             # Gateway tuning overlay (1 script)
└── docs/                     # Detailed per-use-case documentation
    ├── alkube.md
    ├── dns.md
    ├── envoy.md
    ├── build-guide.md
    └── variables.md
```

---

## Build Architecture

```mermaid
flowchart TD
    A["<b>deploy.sh alpine 3.25.1</b>"]:::blue --> B["packer init → validate → build"]:::gray
    B --> C["Alpine 3.25.1 ISO + Answerfile → VirtualBox VM"]:::purple
    C --> D["scripts/init.sh <i>(shared)</i>"]:::gray

    D --> E["<b>alkube</b><br/>Kubernetes Node<br/><sub>containerd · kubelet · kubeadm<br/>kubectl · CNI · calicoctl<br/>8 provisioner scripts</sub>"]:::teal
    D --> F["<b>dns</b><br/>BIND9 DNS Server<br/><sub>named · DNSSEC<br/>security hardening · zones<br/>5 provisioner scripts</sub>"]:::blue
    D --> G["<b>envoy</b><br/>Gateway / Load Balancer<br/><sub>alkube base + kernel/TCP tuning<br/>1M+ FD &amp; conntrack<br/>9 provisioner scripts</sub>"]:::coral

    E --> H["scripts/cleanup.sh <i>(shared)</i>"]:::gray
    F --> H
    G --> H
    H --> I["<b>.ova exported → alpine/output/</b>"]:::green

    classDef blue fill:#dbeafe,stroke:#3b82f6,color:#1e3a5f
    classDef gray fill:#f3f4f6,stroke:#9ca3af,color:#374151
    classDef purple fill:#ede9fe,stroke:#8b5cf6,color:#4c1d95
    classDef teal fill:#ccfbf1,stroke:#14b8a6,color:#134e4a
    classDef coral fill:#ffe4e6,stroke:#f43f5e,color:#881337
    classDef green fill:#d1fae5,stroke:#10b981,color:#064e3b
```

---

## Prerequisites

| Requirement | Minimum Version |
|-------------|----------------|
| [HashiCorp Packer](https://www.packer.io/) | ~> 1.16 |
| [VirtualBox](https://www.virtualbox.org/) | 7.x (ARM64 support) |
| Bash | 4+ |

### Environment Variables

| Variable | Required | Description |
|----------|----------|-------------|
| `ALPINE_ROOT_PASSWORD` | ✅ | Root & SSH password used during build |
| `VM_PASSWORD` | ✅ | Password for the non-root admin user |
| `ALPINE_ISO_VERSION` | ❌ | Overrides the default ISO version |

---

## Building

### All Images

```bash
./deploy.sh alpine 3.25.1
```

This runs `packer init`, validates templates, and builds all three images in parallel.

### A Single Image

```bash
cd alpine
packer init .
packer build -force \
  -var-file=3.25.1/variable.pkrvars.hcl \
  -only="alpine-build.virtualbox-iso.alkube" \
  .
```

Replace `alkube` with `dns` or `envoy` to build a different image.

See [docs/build-guide.md](docs/build-guide.md) for the full build workflow.

---

## Documentation

| Document | Description |
|----------|-------------|
| [Alkube — Kubernetes Node](docs/alkube.md) | What the image contains, services, and post-deploy usage |
| [DNS — BIND9 Server](docs/dns.md) | BIND9 configuration, zones, security, and operations |
| [Envoy — Gateway / LB](docs/envoy.md) | Kernel tuning, network settings, and Envoy deployment |
| [Build Guide](docs/build-guide.md) | Step-by-step build instructions and troubleshooting |
| [Variables Reference](docs/variables.md) | Every Packer variable, its type, default, and purpose |

---

## Adding a New Alpine Version

1. Create a directory under `alpine/` named after the version (e.g. `3.26.0/`).
2. Add `variable.pkrvars.hcl` with the ISO filename, URL, and SHA-256 checksum.
3. Copy and adapt the `cd/answerfile.pkrtpl` template if the installer options change.
4. Build: `./deploy.sh alpine 3.26.0`

---

## Security

- **Secret scanning** — [gitleaks](https://github.com/gitleaks/gitleaks) runs on every commit via a pre-commit hook.
- **SSH hardening** — Root login is disabled in the final image; a non-root admin user with `doas` is provided.
- **BIND9 hardening** (DNS image) — Recursion restricted to trusted ACLs, version string hidden, rate limiting enabled.
- **Sensitive vars** — `ssh_password`, `sa_root_password`, and `vm_password` are marked `sensitive` in Packer and read from environment variables — never stored in files.

---

## License

*Add your license here.*
