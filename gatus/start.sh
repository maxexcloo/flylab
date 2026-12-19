#!/bin/sh
set -eu
export PATH="/app:$PATH"
env -u TAILSCALE_OAUTH_CLIENT_SECRET tailscaled --socket=/var/run/tailscale/tailscaled.sock --state=mem: &
tailscaled_pid=$!
timeout 15 sh -c 'until [ -S /var/run/tailscale/tailscaled.sock ]; do sleep 0.1; done'
printf '%s' "${TAILSCALE_OAUTH_CLIENT_SECRET}?ephemeral=true&preauthorized=true" |
  tailscale up --accept-dns=false --accept-routes=false --advertise-tags=tag:monitoring --auth-key=file:/dev/stdin --hostname=gatus --timeout=60s
unset TAILSCALE_OAUTH_CLIENT_SECRET
# Keep the service hostname for TLS while reaching its device over the tailnet.
while read -r machine hostname; do
  address=$(tailscale ip -4 "$machine") || {
    printf 'Cannot resolve tailnet peer %s for %s\n' "$machine" "$hostname" >&2
    exit 1
  }
  printf '%s %s\n' "$address" "$hostname"
done < /app/tailnet-hosts >> /etc/hosts
gatus &
gatus_pid=$!
status=1
trap 'status=0' INT TERM
# Gatus's /health stays green without a tailnet, so either process exiting must restart the Machine.
while [ "$status" -eq 1 ] && kill -0 "$gatus_pid" && kill -0 "$tailscaled_pid"; do
  sleep 1
done
# Logging out removes the ephemeral node at once, so the next start can reuse the hostname.
tailscale logout || true
kill "$gatus_pid" || true
wait "$gatus_pid" || true
exit "$status"
