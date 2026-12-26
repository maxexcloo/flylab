# Flylab

External monitoring for my homelab on Fly.io at
[status.excloo.com](https://status.excloo.com), running Gatus rendered from
Homelab and Kubelab.

## Credentials

Set `OP_SERVICE_ACCOUNT_TOKEN` in GitHub Actions with read-only access to the
Flylab vault and the application vaults it needs. Keep the service account's
recovery copy in `Homelab/Service Account: flylab`.

Homelab and Kubelab trigger deployments with the `FLYLAB_DISPATCH_TOKEN`
Actions secret, a fine-grained token with Actions write access to
`maxexcloo/flylab`. Update both repositories when rotating it.

Gatus alerts through Pushover, or by Resend email when either field of
`Flylab/Pushover` is empty. Run the Deploy workflow after changing them.

## Deployment

Pushes to `main` and dispatches from Homelab or Kubelab deploy through
[deploy.yaml](.github/workflows/deploy.yaml), which removes Fly secrets not
declared in the rendered `fnox.toml`.

Run the workflow manually without revision inputs after rotating a secret to
force deployment, even when the rendered configuration is unchanged.

## Development

Install the [shared Mise configuration](https://github.com/maxexcloo/dotfiles#shared-tools--tasks)
before running local Mise tasks:

```shell
mise install
mise run check
mise run render
```

Rendering fetches public Homelab and Kubelab `main` branches and prints its
output directory. Override the source revisions, local checkouts or an unused
output path with environment variables:

```shell
HOMELAB_REVISION=<full-commit-sha> KUBELAB_REVISION=<full-commit-sha> mise run render
HOMELAB_DIRECTORY=../homelab KUBELAB_DIRECTORY=../kubelab mise run render
FLYLAB_RENDER_DIRECTORY=/tmp/flylab-render mise run render
```

## Licence

AGPL-3.0 - see [LICENSE](LICENSE).
