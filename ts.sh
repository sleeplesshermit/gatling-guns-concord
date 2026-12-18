#!/bin/sh
set -e
BASE=/data/memoh-concord
TS=$BASE/ts
STATE=$BASE/ts-state
VER=1.106.6
SHA=c5913f5e0ffe507759df6bdc318c6668b808dd798dd48ccdb085403c3b702eb7
mkdir -p "$TS" "$STATE"
if [ ! -x "$TS/tailscaled" ]; then
  cd /tmp
  curl -fsSL -o tailscale.tgz "https://pkgs.tailscale.com/stable/tailscale_${VER}_amd64.tgz"
  echo "$SHA  tailscale.tgz" | sha256sum -c -
  tar xzf tailscale.tgz
  cp "tailscale_${VER}_amd64/tailscale" "tailscale_${VER}_amd64/tailscaled" "$TS/"
  chmod +x "$TS/tailscale" "$TS/tailscaled"
fi
"$TS/tailscale" version | head -1
if ! "$TS/tailscale" --socket="$STATE/tailscaled.sock" status >/dev/null 2>&1; then
  nohup "$TS/tailscaled" --tun=userspace-networking --statedir="$STATE" --state="$STATE/tailscaled.state" --socket="$STATE/tailscaled.sock" > "$STATE/tailscaled.log" 2>&1 &
  sleep 3
fi
echo "--- tailscale up (auth URL below if shown) ---"
"$TS/tailscale" --socket="$STATE/tailscaled.sock" up --ssh --hostname=memoh-t --accept-dns=false || true
"$TS/tailscale" --socket="$STATE/tailscaled.sock" status || true
