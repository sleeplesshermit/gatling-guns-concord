# Memoh Concord+Argo test bundle (staged 2026-12-18, not deployed)

Proven on Tokyo (Concord linux/arm64, 31 MB binary, sha256 b0262ae8...):
- VLESS+WS listener ws-path /pico, allow-insecure, 127.0.0.1 — client dial OK, exit check passed, server RSS ~20 MB
- VLESS+XHTTP stream-up xhttp-config path /pico — also OK locally, RSS ~21 MB
- `concord -t -c <file>` validates (no -d flag with -t); rules must be quoted: ["MATCH,DIRECT"]

Recommendation: WS variant through Argo (cloudflared http2). XHTTP stream-up over
a Cloudflare tunnel is unproven here; WS is the known-good Argo transport.

Deploy checklist (needs Jerry/parent): pick Memoh instance, confirm arch
(uname -m; linux amd64 vs arm64 binary ~31-45 MB), mint/reuse tunnel
(roaming17-memoh-j existed), fill __UUID__/__HOSTNAME__/TUNNEL_TOKEN,
upload bundle as files, run ./run.sh, verify CF API connections + outside probe.
