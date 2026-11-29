#!/bin/sh
set -eu
export PATH="/app:$PATH"
env -u TAILSCALE_OAUTH_CLIENT_SECRET tailscaled --socket=/var/run/tailscale/tailscaled.sock --state=/var/lib/tailscale/tailscaled.state &
# Public probes do not need the tailnet, so start Gatus even when Tailscale fails.
if timeout 15 sh -c 'until [ -S /var/run/tailscale/tailscaled.sock ]; do sleep 0.1; done' &&
  printf '%s' "${TAILSCALE_OAUTH_CLIENT_SECRET}?ephemeral=true&preauthorized=true" |
  tailscale up --accept-dns=false --accept-routes=false --advertise-tags=tag:monitoring --auth-key=file:/dev/stdin --hostname=gatus --timeout=60s; then
  tailnet=true
else
  echo "Tailscale failed to start; private probes will fail" >&2
  tailnet=false
fi
unset TAILSCALE_OAUTH_CLIENT_SECRET
# Keep the service hostname for TLS while reaching its device over the tailnet.
# Public DNS gives these hosts LAN addresses, so pin unresolved ones to
# unroutable TEST-NET-1 to make their probes fail instead.
while read -r machine hostname; do
  if ! $tailnet || ! address=$(tailscale ip -4 "$machine"); then
    echo "No tailnet address for $machine; pinning $hostname to 192.0.2.1" >&2
    address=192.0.2.1
  fi
  printf '%s %s\n' "$address" "$hostname"
done < /app/tailnet-hosts >> /etc/hosts
gatus &
gatus_pid=$!
# Logging out removes the ephemeral node at once, so the next start can reuse the hostname.
trap 'if $tailnet; then tailscale logout; fi; kill "$gatus_pid"' INT TERM
# The trap interrupts the first wait; the second collects Gatus's exit status.
wait "$gatus_pid" || wait "$gatus_pid"
