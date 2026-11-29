# Gatus

External monitoring for my homelab at [status.excloo.com](https://status.excloo.com).

## Inventory

Services opt in to monitoring in their source repositories:

- Kubelab routes opt in with `monitoring.excloo.dev/enabled: "true"`. Routes
  keep their card with `monitoring.excloo.dev/alerts: "false"`. Set
  `monitoring.excloo.dev/name` to give a route a distinct monitoring name.
- Homelab machine services are all listed. `services.<name>.monitoring: true`
  enables their alerts. Typed machines get ICMP checks, and `monitoring: false`
  on a machine keeps its checks but disables their alerts. Set
  `services.<name>.monitoring_name` to override the service name in Gatus.
- Homelab `data/providers.yaml` entries get provider probes unless they set
  `monitoring: false`; Gatus itself is listed with the services. Entries
  declaring `dns` also get DNS probes.

## Credentials

Kubelab routes can declare monitoring headers with
`monitoring.excloo.dev/headers`, using Secret references backed by 1Password.
Routes behind a Kubelab Cloudflare Access application use the
`Cloudflare Access Service Token` item, which Homelab manages.

Homelab dispatches `deploy.yaml` after each validated push. Kubelab dispatches
after a validated push changes the rendered monitoring inventory. Both use the
`FLYLAB_DISPATCH_TOKEN` Actions secret, a fine-grained token with Actions write
access to `maxexcloo/flylab`. Update both repositories when rotating it.

## Rendering

Rendering fetches the public Homelab and Kubelab `main` branches. To pin
revisions or use local checkouts, which include uncommitted changes:

```shell
mise run render
HOMELAB_REVISION=<full-commit-sha> KUBELAB_REVISION=<full-commit-sha> mise run render
HOMELAB_DIRECTORY=../homelab KUBELAB_DIRECTORY=../kubelab mise run render
```

After editing Homelab source data, regenerate `inventory.json` in that checkout
with `hk fix --no-stage --step inventory inventory.json` before rendering.

Manual workflow runs accept the same revisions as `homelab_revision` and
`kubelab_revision`.
