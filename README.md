# provision

Declarative host configuration outside the Talos Kubernetes cluster: **Salt** states (`states/`) and
**Flox** environments per host role (`environments/`).

- `environments/ops/` — bastion / admin hosts (`pulumi`, `talosctl`, `kubectl`, `helm`, `argocd`, `kargo`, `openbao`, `salt`).
- `environments/salt/` — hosts managed by Salt outside the cluster.
- `environments/seal/` — seal hosts (`openbao`), shipped by the `seal` state to `/opt/flox/seal`.
- `states/` — Salt state tree: `common/` (baseline sysctls, every host), `dns/` (Knot DNS, hosts with grain
  `roles: dns`) and `seal/` (seal OpenBao, grain `roles: seal`).
- `pillar/` — pillar tree; `dns.sls` reads the RFC2136 TSIG key from OpenBao (`secret/dns/rfc2136`, written by `iac`).
- `config/master.d/vault.conf` — Salt master → OpenBao via the `salt-master` AppRole (bound to `saltMasterCidrs` in `iac`).
- `config/master.d/roots.conf` — state/pillar roots for a checkout at `/srv/provision`.
- `tests/pillar/` — placeholder pillar for `dagger check`, which renders every state (`state.show_sls`) in a
  Linux container; real pillar reads OpenBao, so it never runs in CI.

## Seal

The cluster OpenBao auto-unseals through the transit key `homelab-unseal` on a separate OpenBao here, so the
unseal key never enters the cluster (a leaked etcd holds only a revocable encrypt/decrypt token). It serves
HTTPS on `:8200` with a self-signed certificate (`/etc/openbao/tls/tls.crt`; the internal CA lives in the
OpenBao it unseals) for `openbao-seal.openbao.svc`, the in-cluster Service `iac` points at this host's IP. Metrics
(`/v1/sys/metrics`) need no token; the cluster scrapes them and alerts when this host is down or sealed.

Bring it up before the cluster, then once: `bao operator init` (keep the Shamir keys offline); `iac` creates the
transit mount, key, policy and token. After every reboot of this host, `bao operator unseal` by hand; the cluster
OpenBao keeps serving meanwhile and only needs it when its own pods restart.

## DNS

Knot serves `homelab.internal` and accepts TSIG-signed RFC2136 updates from ExternalDNS in the cluster, so
every Gateway `HTTPRoute`/`GRPCRoute` hostname resolves without manual records. It runs outside the cluster
on purpose: names keep resolving while the cluster is down. Knot is authoritative only, so the LAN resolver
(router) must forward `homelab.internal` to this host, plus `dns.homelab.internal` must resolve for ExternalDNS.

Salt master prerequisites: `config/master.d/vault.conf` installed under `/etc/salt/master.d/`, and the
`rootCaCert` output of the `iac` stack saved as `/etc/salt/homelab-internal-ca.pem`.

## Verify

```sh
mise install
dagger check   # renders every Salt state against tests/pillar, Trivy, zizmor
```
