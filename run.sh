#!/bin/sh
# Memoh launch: Concord server (127.0.0.1:8001) + cloudflared http2 tunnel.
# Placeholders to fill at deploy: __UUID__ in server-ws.yaml, TUNNEL_TOKEN env.
# Binaries expected beside this script: ./concord ./cloudflared (arch: uname -m)
set -eu
cd "$(dirname "$0")"
echo "arch: $(uname -m)"
chmod +x ./concord ./cloudflared 2>/dev/null || true
./concord -t -c server-ws.yaml
mkdir -p concord-home
./concord run -c server-ws.yaml -d concord-home &
CONCORD_PID=$!
trap 'kill $CONCORD_PID 2>/dev/null || true' EXIT INT TERM
sleep 2
# Memoh is Argo HTTP2-only: pin protocol, no QUIC attempts
exec ./cloudflared tunnel --protocol http2 --no-autoupdate run --token "$TUNNEL_TOKEN"
