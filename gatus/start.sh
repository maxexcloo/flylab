#!/bin/sh
set -eu
export PATH="/app:$PATH"
alive() {
  kill -0 "$1" 2>/dev/null && ! grep -q '^State:[[:space:]]*Z' "/proc/$1/status" 2>/dev/null
}
status=1
tailscale_logged_in=0
gatus_pid=
# shellcheck disable=SC2329
cleanup() {
  # Logging out removes the ephemeral node at once, so the next start can reuse the hostname.
  if [ "$tailscale_logged_in" -eq 1 ]; then
    tailscale logout || true
  fi
  if [ -n "$gatus_pid" ]; then
    kill "$gatus_pid" 2>/dev/null || true
    wait "$gatus_pid" 2>/dev/null || true
  fi
}
trap cleanup EXIT
trap 'status=0' INT TERM
env -u TAILSCALE_OAUTH_CLIENT_SECRET tailscaled --socket=/var/run/tailscale/tailscaled.sock --state=mem: &
tailscaled_pid=$!
timeout 15 sh -c 'until [ -S /var/run/tailscale/tailscaled.sock ]; do sleep 0.1; done'
printf '%s' "${TAILSCALE_OAUTH_CLIENT_SECRET}?ephemeral=true&preauthorized=true" |
  tailscale up --accept-dns=false --accept-routes=false --advertise-tags=tag:monitoring --auth-key=file:/dev/stdin --hostname=gatus --timeout=60s
tailscale_logged_in=1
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
# Gatus's /health stays green without a tailnet, and PID 1 leaves crashed children as zombies.
while [ "$status" -eq 1 ] && alive "$gatus_pid" && alive "$tailscaled_pid" && tailscale status --peers=false >/dev/null 2>&1; do
  sleep 1 || true
done
exit "$status"
