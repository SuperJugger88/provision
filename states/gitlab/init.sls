# Self-hosted GitLab CE (Omnibus) for internal CI: off-cluster, so the cluster's own pipelines and its rebuild
# never depend on the cluster. Group, runner and CI/CD variables are managed by `iac` (internal/gitlab); the
# runner runs in the cluster (gitops `gitlab-runner`) against the in-cluster Dagger engine.
{%- set gitlab = pillar['gitlab'] %}

# Packages come through Artifact Keeper (Debian remote of packages.gitlab.com), the key through its generic remote.
/etc/apt/keyrings/gitlab.asc:
  file.managed:
    - source: {{ gitlab['apt_key_url'] }}
    - source_hash: {{ gitlab['apt_key_sha256'] }}
    - makedirs: true
    - mode: "0644"

gitlab-ce-repo:
  pkgrepo.managed:
    - name: deb [signed-by=/etc/apt/keyrings/gitlab.asc] {{ gitlab['apt_url'] }} {{ grains['oscodename'] }} main
    - file: /etc/apt/sources.list.d/gitlab-ce.list
    - require:
      - file: /etc/apt/keyrings/gitlab.asc
      - cmd: /usr/local/share/ca-certificates/homelab-internal.crt

# The internal CA: apt (Artifact Keeper), saltext-vault (OpenBao) and GitLab itself (Zitadel, RustFS).
/usr/local/share/ca-certificates/homelab-internal.crt:
  file.managed:
    - contents_pillar: pki:ca
    - mode: "0644"
  cmd.run:
    - name: update-ca-certificates
    - onchanges:
      - file: /usr/local/share/ca-certificates/homelab-internal.crt

/etc/salt/homelab-internal-ca.pem:
  file.managed:
    - contents_pillar: pki:ca
    - mode: "0644"

/etc/gitlab/trusted-certs/homelab-internal.crt:
  file.managed:
    - contents_pillar: pki:ca
    - makedirs: true
    - mode: "0644"

gitlab-ce:
  pkg.installed:
    - version: {{ gitlab['version'] }}
    - hold: true
    - update_holds: true
    - require:
      - pkgrepo: gitlab-ce-repo

/etc/gitlab/ssl/gitlab.key:
  x509.private_key_managed:
    - algo: ec
    - keysize: 256
    - makedirs: true
    - mode: "0600"

# Signed by the internal PKI (role `salt-hosts`, limited to `saltHostNames` in iac) with a minion token the
# master issues; renewed by every highstate within 30 days of expiry.
/etc/gitlab/ssl/gitlab.crt:
  vault_pki.certificate_managed:
    - common_name: {{ gitlab['host'] }}
    - role_name: salt-hosts
    - private_key: /etc/gitlab/ssl/gitlab.key
    - ttl: 90d
    - days_remaining: 30
    - require:
      - x509: /etc/gitlab/ssl/gitlab.key
      - file: /etc/salt/homelab-internal-ca.pem

/etc/gitlab/gitlab.rb:
  file.managed:
    - source: salt://gitlab/files/gitlab.rb.jinja
    - template: jinja
    - mode: "0600"
    - require:
      - pkg: gitlab-ce

gitlab-reconfigure:
  cmd.run:
    - name: gitlab-ctl reconfigure
    - onchanges:
      - pkg: gitlab-ce
      - file: /etc/gitlab/gitlab.rb
      - file: /etc/gitlab/trusted-certs/homelab-internal.crt
      - vault_pki: /etc/gitlab/ssl/gitlab.crt

# Repositories, database and uploads (not CI artifacts) to RustFS bucket `gitlab-backups`. Not included: /etc/gitlab
# (gitlab.rb is this state; gitlab-secrets.json must be kept off-host by hand, without it a restore loses
# encrypted CI variables and 2FA).
gitlab-backup:
  cron.present:
    - name: /opt/gitlab/bin/gitlab-backup create CRON=1 SKIP=artifacts
    - identifier: gitlab-backup
    - user: root
    - hour: 2
    - minute: 30
    - require:
      - pkg: gitlab-ce
