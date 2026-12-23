# provision

Declarative host configuration outside the Talos Kubernetes cluster: **Salt** states (`states/`) and
**Flox** environments per host role (`environments/`).

- `environments/ops/` — bastion / admin hosts (`pulumi`, `talosctl`, `kubectl`, `helm`, `argocd`, `kargo`, `openbao`, `salt`).
- `environments/salt/` — hosts managed by Salt outside the cluster.
- `environments/seal/` — seal hosts (`openbao`), shipped by the `seal` state to `/opt/flox/seal`.
- `environments/state/` — state hosts (`rustfs`), shipped by the `state` state to `/opt/flox/state`.
- `states/` — Salt state tree: `common/` (baseline sysctls, every host), `dns/` (Knot DNS, hosts with grain
  `roles: dns`), `seal/` (seal OpenBao, grain `roles: seal`), `state/` (Pulumi state store, grain `roles: state`)
  and `gitlab/` (GitLab CE, grain `roles: gitlab`).
- `pillar/` — pillar tree; secrets come from OpenBao KV written by `iac` (`dns.sls`: TSIG key, `gitlab.sls`: Zitadel
  client and RustFS keys), `pki.sls` carries the internal root CA, `mine.sls` publishes every minion's addresses.
- `config/master.d/vault.conf` — Salt master → OpenBao via the `salt-master` AppRole (bound to `saltMasterCidrs` in
  `iac`); minions get short-lived tokens that may only sign certificates for `saltHostNames` (`vault_pki`).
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

## State

A single-node RustFS on `:9000` holds the Pulumi state of `iac` (bucket `pulumi-state`), outside the cluster that
state rebuilds; secrets inside it are encrypted by the transit key `homelab-pulumi` on the seal OpenBao, never by
this host. Salt generates the access keys once (`/etc/rustfs/credentials`, never replaced) and a self-signed
certificate (`/etc/rustfs/tls/rustfs_cert.pem`). Create the bucket once from an `ops` host, then log in as in the
`iac` README:

```sh
AWS_ACCESS_KEY_ID=pulumi AWS_SECRET_ACCESS_KEY=<from credentials> AWS_CA_BUNDLE=rustfs_cert.pem \
  aws s3 mb s3://pulumi-state --endpoint-url https://<state-host>:9000
```

Back the host's `/var/lib/rustfs/data` up off-host: it is the only copy of the state.

## GitLab

GitLab CE (Omnibus, pinned and held) is the internal CI: off-cluster, so the cluster's pipelines and its rebuild
never run on the cluster they change. Packages come through Artifact Keeper (Debian remote `gitlab-ce-remote`,
signing key through the generic remote, pinned by hash); TLS is a certificate from the internal PKI, renewed by
highstate; sign-in is Zitadel OIDC only; daily backups go to RustFS bucket `gitlab-backups`. Registry, Pages,
KAS and the bundled Prometheus are off.

`iac` (`enableGitLab`, with an admin token) then creates the group, the cluster runner (gitops `gitlab-runner`,
Kubernetes executor, jobs connect to the in-cluster Dagger engine), the group CI/CD variables and the OpenBao
JWT role through which protected pipelines sign images.

Order: platform stack (Zitadel client `sso/gitlab`, RustFS user `storage/gitlab`, PKI role `salt-hosts`), then
`state.apply` on the host, then the first admin login (`/etc/gitlab/initial_root_password`, valid 24 h) to create
the token for `iac`. Keep `/etc/gitlab/gitlab-secrets.json` off-host: backups exclude it, and a restore without
it loses encrypted CI variables and 2FA.

Requires `saltext-vault` on master and minions (`vault.read_secret`, `vault_pki`).

## DNS

Knot serves `homelab.internal` and accepts TSIG-signed RFC2136 updates from ExternalDNS in the cluster, so
every Gateway `HTTPRoute`/`GRPCRoute` hostname resolves without manual records. It runs outside the cluster
on purpose: names keep resolving while the cluster is down. Off-cluster services (`dns:hosts` in pillar, e.g.
`gitlab`) are zones of their own, owned by Salt and filled from the Salt mine with the addresses of the minions
holding that role; ExternalDNS never touches them. Knot is authoritative only, so the LAN resolver
(router) must forward `homelab.internal` to this host, plus `dns.homelab.internal` must resolve for ExternalDNS.

Salt master prerequisites: `config/master.d/vault.conf` installed under `/etc/salt/master.d/`, and the
`rootCaCert` output of the `iac` stack saved as `/etc/salt/homelab-internal-ca.pem`.

## Verify

```sh
mise install
mise run check          # seconds, local Salt: renders every state against tests/pillar (macOS: needs Homebrew-style openssl)
dagger check --env ci   # CI gate: the same render in a Debian image, Trivy, zizmor
```
