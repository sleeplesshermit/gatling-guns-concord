# Gatling Guns × Concord — one-day recap (2026-12-18)

What we did with [Concord](https://github.com/), the Rust proxy core from
FlClash (v0.1.0+3, GPL-3.0), in a single day: swapped it into a Windows
client, proved it server-side, deployed it on a constrained cloud
workspace, and measured exactly where it stops working.

## 1. Gatling Guns v1.4.1 — Concord core swap

[Gatling Guns](https://github.com/sleeplesshermit/gatling-guns) is a small
Windows app: up to 6 local SOCKS5 slots from node links/subscriptions,
all-on at a glance. v1.3 ran two cores (sing-box + xray). v1.4 replaced
both with a single Concord core:

- REALITY, Hysteria2 and Danfeng XHTTP-h3 nodes all work natively
- Multi-listener pinned SOCKS ports, per-slot auto-select
- mihomo YAML entries pass through (TUIC/AnyTLS/WireGuard YAML work)
- **Memory on Windows: 17.8 MB total** (app 7.0 MB + concord 10.8 MB),
  down from 21.7 MB for the dual-core v1.3
- Live-verified from Xiamen: all 6 test nodes alive, fastest 426 ms

### Lesson: mainland-blocked DNS

v1.4.0 hostname nodes all tested "dead" from Xiamen while IP variants
worked. Root cause: Concord resolved proxy hostnames only via DoH
1.1.1.1/8.8.8.8, which is blocked in mainland China. Testing from Tokyo
hid it completely. v1.4.1 fix:

```yaml
proxy-server-nameserver: [223.5.5.5, 119.29.29.29]  # AliDNS / DNSPod plain DNS
```

**Simulate mainland-blocked dependencies; a Tokyo vantage hides them.**

## 2. Concord server-side proof

Concord as a *server* (not just client), proven locally first:

- VLESS+WS listener (`ws-path: /pico`, loopback) — client dial OK, RSS ~20 MB
- VLESS+XHTTP stream-up (`xhttp-config: {path: /pico, mode: stream-up}`) — also OK locally, RSS ~21 MB
- Gotchas: `concord -t -c <file>` takes no `-d`; rules must be quoted `["MATCH,DIRECT"]`

Templates: [`server-ws.yaml`](server-ws.yaml),
[`server-xhttp.yaml`](server-xhttp.yaml),
[`server-dual.yaml`](server-dual.yaml) (WS+XHTTP side by side),
[`client.yaml`](client.yaml). Placeholders only — fill `__UUID__` /
`__HOSTNAME__` yourself. Proof notes: [`PROOF.md`](PROOF.md).

## 3. Memoh-T deploy — VLESS+WS via Argo, live

Deployed Concord + cloudflared on a Memoh cloud workspace (x86_64,
2 GB RAM, 20 GB disk, no root, no public ports):

- VLESS+WS on `127.0.0.1:8001`, Cloudflare Tunnel pinned
  `--protocol http2` (Memoh is HTTP2-only for Argo; QUIC/UDP blocked)
- Verified with two witnesses: CF API showed 4 tunnel connections,
  outside probe returned the origin's answer (not 530)
- E2E: Tokyo exit, **~72 Mbps**, 212–328 ms from Tokyo;
  confirmed working from Xiamen
- Launch script: [`run.sh`](run.sh) (binaries fetched at deploy,
  tunnel token via env, never in repo)

## 4. XHTTP-over-Argo: incompatible (measured)

Added an XHTTP inbound beside WS (port 8002, path-routed through the
same tunnel). Server and tunnel both healthy — a plain GET on the XHTTP
path returns 404, which is normal (XHTTP expects POST streams).

Dialed from a Concord client, **all 8 variants failed**:

| Mode | ALPN h2 | ALPN http/1.1 |
|---|---|---|
| stream-up | timeout | timeout |
| packet-up | timeout | timeout |
| stream-one | fast-fail | timeout |
| auto | timeout | timeout |

Verdict: XHTTP does not survive an Argo http2 tunnel (stream-up POST
buffering / stream rejection). WS is the working Argo transport;
XHTTP needs a direct-IP host.

## 5. Tailscale on a terminal-only host

Memoh workspaces expose no SSH port — only a web terminal. Installed
Tailscale userspace networking + Tailscale SSH inside the workspace
([`ts.sh`](ts.sh)):

- Joined the tailnet fine, but **UDP is blocked in Memoh**, so it is
  DERP-only, and SSH from the Muse VM hung on the DERP path
- Lesson: `tailscaled` needs `--statedir` or it has nowhere to put SSH
  host keys — *"unable to get SSH host keys, SSH will appear as
  disabled: no var root for ssh keys"*. The script in this repo
  includes the fix.
- Standing rule adopted: terminal-only host → propose/install
  Tailscale first, instead of repeated web-terminal sessions.

## Memoh constraints (measured)

- UDP blocked (kills QUIC, Hysteria2, WireGuard direct, Tailscale direct)
- No public ports / no direct inbound IP — tunnel or nothing
- Argo works HTTP2-only
- Born paralyzed, yet the WS node runs at 72 Mbps

## Files

| File | What |
|---|---|
| `server-ws.yaml` | Concord VLESS+WS server (Argo-friendly) |
| `server-xhttp.yaml` | Concord VLESS+XHTTP server (direct-IP hosts) |
| `server-dual.yaml` | Both listeners, path-routed |
| `client.yaml` | Client profile template |
| `run.sh` | Concord + cloudflared http2 launch |
| `ts.sh` | Tailscale userspace + SSH install (with statedir fix) |
| `PROOF.md` | Original server-side proof notes |
