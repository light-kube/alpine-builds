# Alkube — Alpine Kubernetes Node Image

The **alkube** image is a minimal Alpine Linux VM pre-configured to join a Kubernetes cluster.
After import, the VM is ready for `kubeadm init` (control-plane) or `kubeadm join` (worker).

---

## What's Installed

| Component | Source | Notes |
|-----------|--------|-------|
| **containerd** | Alpine APK | CRI runtime, cgroupfs driver (OpenRC standard) |
| **kubelet** | Alpine APK | Node agent — enabled at boot via OpenRC |
| **kubeadm** | Alpine APK | Cluster bootstrap tool |
| **kubectl** | Alpine APK | CLI for the Kubernetes API |
| **CNI plugins** | Alpine APK | Standard plugins (`/opt/cni/bin/`) |
| **calicoctl** | GitHub release (v3.33.1) | Calico diagnostic and management CLI |
| **doas** | Alpine APK | Minimal `sudo` alternative for the admin user |

---

## Provisioning Pipeline

Scripts run in numbered order during the Packer build:

```mermaid
flowchart TD
    A["<b>init.sh</b><br/><sub>APK repos · update · upgrade</sub>"]:::shared --> B
    B["<b>00-setup-user.sh</b><br/><sub>Admin user · doas · SSH hardening</sub>"]:::alkube --> C
    C["<b>10-packages.sh</b><br/><sub>containerd · kubelet · kubeadm · kubectl<br/>CNI plugins · calicoctl</sub>"]:::alkube --> D
    D["<b>20-kernel.sh</b><br/><sub>Kernel modules · sysctl settings</sub>"]:::alkube --> E
    E["<b>30-containerd.sh</b><br/><sub>CRI config · cgroupfs driver</sub>"]:::alkube --> F
    F["<b>40-cni.sh</b><br/><sub>/etc/cni/net.d/ · loopback config</sub>"]:::alkube --> G
    G["<b>50-kubelet.sh</b><br/><sub>Kubelet base configuration</sub>"]:::alkube --> H
    H["<b>60-services.sh</b><br/><sub>Enable OpenRC boot services</sub>"]:::alkube --> I
    I["<b>100-cleanup.sh</b><br/><sub>Remove PKI · etcd · containerd state</sub>"]:::alkube --> J
    J["<b>cleanup.sh</b><br/><sub>SSH keys · logs · disk zero</sub>"]:::shared

    classDef shared fill:#f3f4f6,stroke:#9ca3af,color:#374151
    classDef alkube fill:#ccfbf1,stroke:#14b8a6,color:#134e4a
```

| # | Script | Purpose |
|---|--------|---------|
| — | `scripts/init.sh` | APK repository fix, `apk update && upgrade` |
| 00 | `scripts/alkube/00-setup-user.sh` | Create non-root admin user, configure `doas`, harden SSH |
| 10 | `scripts/alkube/10-packages.sh` | Install containerd, K8s components, CNI plugins, calicoctl |
| 20 | `scripts/alkube/20-kernel.sh` | Load kernel modules, apply sysctl settings |
| 30 | `scripts/alkube/30-containerd.sh` | Write containerd config (`/etc/containerd/config.toml`) |
| 40 | `scripts/alkube/40-cni.sh` | Prepare `/etc/cni/net.d/` and loopback config |
| 50 | `scripts/alkube/50-kubelet.sh` | Write kubelet base configuration |
| 60 | `scripts/alkube/60-services.sh` | Enable OpenRC services for boot |
| 100 | `scripts/alkube/100-cleanup.sh` | Remove PKI, etcd data, containerd state |
| — | `scripts/cleanup.sh` | Shared post-build cleanup (SSH keys, logs, disk zero) |

---

## Software Stack

```mermaid
block-beta
    columns 1
    block:userspace["Userspace"]
        columns 3
        kubectl kubeadm calicoctl
    end
    block:runtime["Container Runtime"]
        columns 2
        kubelet containerd
    end
    block:networking["Networking"]
        columns 3
        CNI["CNI Plugins"] Calico["Calico (deploy-time)"] iptables
    end
    block:kernel["Kernel"]
        columns 4
        overlay br_netfilter vxlan nf_conntrack
    end
    block:os["Alpine Linux 3.25.1 · aarch64 · OpenRC"]
        columns 1
        VirtualBox["VirtualBox VM · EFI · virtio"]
    end

    style userspace fill:#dbeafe,stroke:#3b82f6,color:#1e3a5f
    style runtime fill:#ccfbf1,stroke:#14b8a6,color:#134e4a
    style networking fill:#ede9fe,stroke:#8b5cf6,color:#4c1d95
    style kernel fill:#fef3c7,stroke:#f59e0b,color:#78350f
    style os fill:#f3f4f6,stroke:#9ca3af,color:#374151
```

---

## Kernel Modules

Loaded at boot via `/etc/modules-load.d/`:

- `overlay` — OverlayFS for containerd
- `br_netfilter` — Bridge-level netfilter for pod networking
- `vxlan` — VXLAN encapsulation (Calico / overlay networks)
- `nf_conntrack` — Connection tracking

---

## Sysctl Tuning

Applied via `/etc/sysctl.d/`:

| Setting | Value | Reason |
|---------|-------|--------|
| `net.ipv4.ip_forward` | `1` | Pod-to-pod routing |
| `net.ipv6.conf.all.forwarding` | `1` | Dual-stack support |
| `net.bridge.bridge-nf-call-iptables` | `1` | kube-proxy iptables rules |
| `net.bridge.bridge-nf-call-ip6tables` | `1` | IPv6 iptables bridging |
| `net.netfilter.nf_conntrack_max` | `131072` | Increased connection tracking table |
| `fs.inotify.max_user_watches` | `524288` | Sufficient watchers for large clusters |
| `fs.inotify.max_user_instances` | `8192` | Inotify instances for monitoring tools |

---

## OpenRC Services

| Service | Runlevel | Description |
|---------|----------|-------------|
| `cgroups` | boot | Control-group hierarchy |
| `networking` | boot | Network interfaces |
| `containerd` | default | Container runtime |
| `kubelet` | default | Kubernetes node agent |

---

## User Accounts

| User | Purpose | Auth |
|------|---------|------|
| `root` | Build-time only | SSH login **disabled** in final image |
| `alkube` | Day-to-day admin | Password auth, `doas` for privilege escalation |

The username is controlled by the `vm_username` variable (default: `alkube`).

---

## Post-Deploy Usage

### Initialize a Control-Plane Node

```bash
sudo kubeadm init \
  --pod-network-cidr=10.244.0.0/16 \
  --service-cidr=10.96.0.0/12
```

### Join a Worker Node

```bash
sudo kubeadm join <control-plane-ip>:6443 \
  --token <token> \
  --discovery-token-ca-cert-hash sha256:<hash>
```

### Install Calico CNI

After `kubeadm init`, apply the Calico manifest from the control plane:

```bash
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.33.1/manifests/calico.yaml
```

---

## OVA Output

```
alpine/output/alkube-<version>-<arch>.ova
```

Import into VirtualBox or any OVF-compatible hypervisor.
