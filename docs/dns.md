# DNS — BIND9 Server Image

The **dns** image is a dedicated Alpine Linux VM running BIND 9 as an authoritative and recursive DNS server,
pre-configured with security hardening, structured logging, and example zone templates.

---

## What's Installed

| Component | Source | Notes |
|-----------|--------|-------|
| **bind** (named) | Alpine APK | BIND 9 DNS server |
| **bind-tools** | Alpine APK | `dig`, `host`, `nslookup`, etc. |
| **bind-dnssec-tools** | Alpine APK | DNSSEC key generation and signing |
| **doas** | Alpine APK | Minimal `sudo` alternative |

---

## Provisioning Pipeline

```mermaid
flowchart TD
    A["<b>init.sh</b><br/><sub>APK repos · update · upgrade</sub>"]:::shared --> B
    B["<b>00-setup-user.sh</b><br/><sub>Admin user · doas · SSH hardening</sub>"]:::dns --> C
    C["<b>10-packages.sh</b><br/><sub>bind · bind-tools · bind-dnssec-tools</sub>"]:::dns --> D
    D["<b>20-configure.sh</b><br/><sub>named.conf · zones · logging · security</sub>"]:::dns --> E
    E["<b>30-services.sh</b><br/><sub>Enable named · networking · logrotate</sub>"]:::dns --> F
    F["<b>100-cleanup.sh</b><br/><sub>Remove RNDC key · journals · cache</sub>"]:::dns --> G
    G["<b>cleanup.sh</b><br/><sub>SSH keys · logs · disk zero</sub>"]:::shared

    classDef shared fill:#f3f4f6,stroke:#9ca3af,color:#374151
    classDef dns fill:#dbeafe,stroke:#3b82f6,color:#1e3a5f
```

| # | Script | Purpose |
|---|--------|---------|
| — | `scripts/init.sh` | APK repository fix, `apk update && upgrade` |
| 00 | `scripts/dns/00-setup-user.sh` | Create non-root admin user, configure `doas`, harden SSH |
| 10 | `scripts/dns/10-packages.sh` | Install BIND9, bind-tools, bind-dnssec-tools |
| 20 | `scripts/dns/20-configure.sh` | Write full BIND9 configuration, zones, logging |
| 30 | `scripts/dns/30-services.sh` | Enable named, networking, logrotate |
| 100 | `scripts/dns/100-cleanup.sh` | Remove RNDC key, journals, cache (regenerated on boot) |
| — | `scripts/cleanup.sh` | Shared post-build cleanup |

---

## Query Resolution Architecture

```mermaid
flowchart LR
    Client["🖥️ Client"]:::ext --> named["<b>named</b><br/><sub>BIND9</sub>"]:::dns

    named -->|"Authoritative?"| Zones["📂 Local Zones<br/><sub>example.local<br/>192.168.1.0/24 rev</sub>"]:::zone
    named -->|"Recursive<br/>(trusted ACL only)"| Forwarders:::fwd

    subgraph Forwarders["Upstream Forwarders"]
        CF["1.1.1.1<br/><sub>Cloudflare</sub>"]
        GG["8.8.8.8<br/><sub>Google</sub>"]
    end

    named --> Logging["📝 Logging<br/><sub>query · security<br/>default · transfer</sub>"]:::log
    named --> Security["🛡️ Security<br/><sub>rate-limit · DNSSEC<br/>version hidden</sub>"]:::sec

    classDef ext fill:#f3f4f6,stroke:#9ca3af,color:#374151
    classDef dns fill:#dbeafe,stroke:#3b82f6,color:#1e3a5f
    classDef zone fill:#ccfbf1,stroke:#14b8a6,color:#134e4a
    classDef fwd fill:#fef3c7,stroke:#f59e0b,color:#78350f
    classDef log fill:#ede9fe,stroke:#8b5cf6,color:#4c1d95
    classDef sec fill:#ffe4e6,stroke:#f43f5e,color:#881337
```

---

## BIND9 Configuration

The `20-configure.sh` script writes a complete `/etc/bind/named.conf` covering:

### Security Hardening

| Feature | Detail |
|---------|--------|
| **Recursion** | Restricted to `trusted` ACL (localhost + RFC1918 ranges) |
| **Version hiding** | `version "not disclosed";` |
| **Rate limiting** | Configured to mitigate DNS amplification attacks |
| **DNSSEC validation** | Enabled with automatic trust-anchor management |
| **Zone transfers** | Restricted to `none` by default |

### Forwarding

Upstream forwarders (used when the server cannot resolve authoritatively):

- `1.1.1.1` — Cloudflare
- `8.8.8.8` — Google

### Logging Channels

| Channel | Destination | Content |
|---------|-------------|---------|
| `default_log` | File | General server messages |
| `query_log` | File | All client queries |
| `security_log` | File | Security events (denied, rate-limited) |
| `transfer_log` | File | Zone transfer events |

### Example Zones

The image ships with **template zones** for reference:

| Zone | Type | File |
|------|------|------|
| `example.local` | Forward | `/var/bind/zones/example.local.zone` |
| `1.168.192.in-addr.arpa` | Reverse | `/var/bind/zones/192.168.1.rev` |

> Replace these with your actual zones after deployment.

---

## OpenRC Services

| Service | Runlevel | Description |
|---------|----------|-------------|
| `named` | default | BIND9 DNS server |
| `networking` | boot | Network interfaces |

---

## User Accounts

| User | Purpose | Auth |
|------|---------|------|
| `root` | Build-time only | SSH login **disabled** in final image |
| Non-root admin | Day-to-day admin | Password auth, `doas` for privilege escalation |

---

## Post-Deploy Usage

### Verify BIND Is Running

```bash
rc-service named status
dig @localhost example.local
```

### Add a New Zone

1. Create the zone file in `/var/bind/zones/`:

   ```
   $TTL 86400
   @  IN  SOA  ns1.myzone.local. admin.myzone.local. (
              2024010101 ; Serial
              3600       ; Refresh
              900        ; Retry
              604800     ; Expire
              86400 )    ; Minimum TTL
      IN  NS   ns1.myzone.local.
   ns1 IN  A    192.168.1.10
   ```

2. Add the zone to `/etc/bind/named.conf`:

   ```
   zone "myzone.local" {
       type master;
       file "/var/bind/zones/myzone.local.zone";
   };
   ```

3. Reload:

   ```bash
   rndc reload
   ```

### Regenerate RNDC Key

The RNDC key is removed during build and regenerated on first boot. To manually regenerate:

```bash
rndc-confgen -a
rc-service named restart
```

### Enable DNSSEC for a Zone

```bash
dnssec-keygen -a ECDSAP256SHA256 -n ZONE myzone.local
dnssec-signzone -o myzone.local /var/bind/zones/myzone.local.zone
```

---

## OVA Output

```
alpine/output/dns-<version>-<arch>.ova
```
