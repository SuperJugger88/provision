# provision

Declarative host configuration outside the Talos Kubernetes cluster: **Salt** states (`states/`) and
**Flox** environments per host role (`environments/`).

- `environments/ops/` — bastion / admin hosts (`pulumi`, `talosctl`, `kubectl`, `helm`, `argocd`, `kargo`, `openbao`, `salt`).
- `environments/salt/` — hosts managed by Salt outside the cluster.
- `states/` — baseline Salt state tree (`top.sls`, `common/`).
