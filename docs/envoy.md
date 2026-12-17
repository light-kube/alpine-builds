# Envoy — Gateway / Load Balancer Image

The **envoy** image extends the [alkube](alkube.md) Kubernetes node image with aggressive kernel
and network tuning optimized for running [Envoy Proxy](https://www.envoyproxy.io/) as a
high-throughput gateway or load balancer.

---

## Relationship to Alkube

The envoy build runs **all alkube provisioning scripts** plus one additional overlay:

```mermaid
flowchart TD
    A["<b>init.sh</b>"]:::shared --> B
    B["00-setup-user.sh"]:::alkube --> C
    C["10-packages.sh"]:::alkube --> D
    D["20-kernel.sh"]:::alkube --> ENVOY

    ENVOY["⚡ <b>25-gateway-tuning.sh</b><br/><sub>Kernel · TCP · FD · ARP tuning</sub>"]:::envoy --> E

    E["30-containerd.sh"]:::alkube --> F
    F["40-cni.sh"]:::alkube --> G
    G["50-kubelet.sh"]:::alkube --> H
    H["60-services.sh"]:::alkube --> I
    I["100-cleanup.sh"]:::alkube --> J
    J["<b>cleanup.sh</b>"]:::shared

    classDef shared fill:#f3f4f6,stroke:#9ca3af,color:#374151
    classDef alkube fill:#ccfbf1,stroke:#14b8a6,color:#134e4a
    classDef envoy fill:#ffe4e6,stroke:#f43f5e,color:#881337
```

> 🟢 Teal = inherited from alkube &nbsp;&nbsp; 🔴 Red = envoy-specific overlay

Everything documented in [alkube.md](alkube.md) applies. This page covers only the
**additional tuning** provided by `25-gateway-tuning.sh`.

---

## Kernel & Network Tuning

### Connection Tracking

| Setting | Alkube Default | Envoy Value | Reason |
|---------|---------------|-------------|--------|
| `nf_conntrack_max` | 131,072 | **1,048,576** | 8× capacity for high-connection-count proxying |

### File Descriptors

| Setting | Value | Reason |
|---------|-------|--------|
| `fs.file-max` | 1,048,576 | System-wide FD ceiling |
| `fs.nr_open` | 1,048,576 | Per-process FD ceiling |
| `/etc/security/limits.conf` nofile | 1,048,576 (soft & hard) | User-level FD limit |
| containerd `rc_ulimit` | `-n 1048576` | FD limit for containerd and child processes |

### TCP Stack

| Setting | Value | Reason |
|---------|-------|--------|
| `net.core.somaxconn` | 65,535 | Maximum pending connections |
| `net.ipv4.tcp_max_syn_backlog` | 65,535 | SYN queue depth |
| `net.ipv4.tcp_tw_reuse` | 1 | Reuse TIME_WAIT sockets for new connections |
| `net.core.rmem_max` | 16,777,216 (16 MB) | Maximum TCP receive buffer |
| `net.core.wmem_max` | 16,777,216 (16 MB) | Maximum TCP send buffer |
| `net.ipv4.tcp_rmem` | 4096 / 87380 / 16,777,216 | TCP receive buffer (min / default / max) |
| `net.ipv4.tcp_wmem` | 4096 / 65536 / 16,777,216 | TCP send buffer (min / default / max) |

### Ephemeral Ports

| Setting | Value | Reason |
|---------|-------|--------|
| `net.ipv4.ip_local_port_range` | 1024 – 65535 | Full ephemeral port range for outbound connections |

### ARP Cache

Sized for large clusters or environments with many endpoints:

| Setting | Value |
|---------|-------|
| `net.ipv4.neigh.default.gc_thresh1` | 4,096 |
| `net.ipv4.neigh.default.gc_thresh2` | 8,192 |
| `net.ipv4.neigh.default.gc_thresh3` | 16,384 |
| `net.ipv6.neigh.default.gc_thresh1` | 4,096 |
| `net.ipv6.neigh.default.gc_thresh2` | 8,192 |
| `net.ipv6.neigh.default.gc_thresh3` | 16,384 |

---

## Alkube vs Envoy — Tuning Comparison

```mermaid
flowchart LR
    subgraph ALKUBE["<b>alkube</b> (base)"]
        A1["nf_conntrack_max<br/><b>131,072</b>"]
        A2["fs.file-max<br/><b>default</b>"]
        A3["somaxconn<br/><b>default</b>"]
        A4["TCP buffers<br/><b>default</b>"]
        A5["Ephemeral ports<br/><b>32768–60999</b>"]
    end
    subgraph ENVOY["<b>envoy</b> (tuned)"]
        E1["nf_conntrack_max<br/><b>1,048,576</b> ⬆️ 8×"]
        E2["fs.file-max<br/><b>1,048,576</b>"]
        E3["somaxconn<br/><b>65,535</b>"]
        E4["TCP buffers<br/><b>16 MB max</b>"]
        E5["Ephemeral ports<br/><b>1024–65535</b>"]
    end

    A1 -.->|"8×"| E1
    A2 -.->|"+"| E2
    A3 -.->|"+"| E3
    A4 -.->|"+"| E4
    A5 -.->|"wider"| E5

    style ALKUBE fill:#ccfbf1,stroke:#14b8a6,color:#134e4a
    style ENVOY fill:#ffe4e6,stroke:#f43f5e,color:#881337
```

---

## When to Use This Image

Use **envoy** instead of **alkube** when the node will:

- Run Envoy as an **ingress gateway** or **edge proxy**
- Handle **high connection counts** (10k+ concurrent)
- Serve as a **load balancer** for internal services
- Run in a topology where **low-latency proxying** is critical

For standard Kubernetes workloads that don't involve high-throughput proxying,
use the lighter [alkube](alkube.md) image.

---

## Post-Deploy: Running Envoy

The image does **not** include Envoy itself — it provides the tuned kernel environment.
Deploy Envoy as a Kubernetes workload after bootstrapping the cluster:

### Option 1 — Envoy Gateway (Kubernetes Gateway API)

```bash
kubectl apply -f https://github.com/envoyproxy/gateway/releases/latest/download/install.yaml
```

### Option 2 — Standalone Envoy Pod

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: envoy
spec:
  containers:
  - name: envoy
    image: envoyproxy/envoy:v1.31-latest
    ports:
    - containerPort: 10000
    volumeMounts:
    - name: config
      mountPath: /etc/envoy
  volumes:
  - name: config
    configMap:
      name: envoy-config
```

### Verify Tuning is Active

```bash
# Connection tracking
sysctl net.netfilter.nf_conntrack_max
# Expected: 1048576

# File descriptors
ulimit -n
# Expected: 1048576

# TCP backlog
sysctl net.core.somaxconn
# Expected: 65535
```

---

## OVA Output

```
alpine/output/envoy-<version>-<arch>.ova
```
