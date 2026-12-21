# provision

Declarative host configuration outside the Talos Kubernetes cluster: **Salt** states (`states/`) and
**Flox** environments per host role (`environments/`).

- `environments/ops/` — bastion / admin hosts (`pulumi`, `talosctl`, `kubectl`, `helm`, `argocd`, `kargo`, `openbao`, `salt`).
- `environments/salt/` — hosts managed by Salt outside the cluster.
- `states/` — Salt state tree: `common/` (baseline sysctls, every host) and `dns/` (Knot DNS, hosts with grain `roles: dns`).
- `pillar/` — pillar tree; `dns.sls` reads the RFC2136 TSIG key from OpenBao (`secret/dns/rfc2136`, written by `iac`).
- `config/master.d/vault.conf` — Salt master → OpenBao via the `salt-master` AppRole (bound to `saltMasterCidrs` in `iac`).

## DNS

Knot serves `homelab.internal` and accepts TSIG-signed RFC2136 updates from ExternalDNS in the cluster, so
every Gateway `HTTPRoute`/`GRPCRoute` hostname resolves without manual records. It runs outside the cluster
on purpose: names keep resolving while the cluster is down. Knot is authoritative only, so the LAN resolver
(router) must forward `homelab.internal` to this host, plus `dns.homelab.internal` must resolve for ExternalDNS.

Salt master prerequisites: `config/master.d/vault.conf` installed under `/etc/salt/master.d/`, and the
`rootCaCert` output of the `iac` stack saved as `/etc/salt/homelab-internal-ca.pem`.
