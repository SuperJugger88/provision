# Rendered on the Salt master, which reads OpenBao through its `salt-master` AppRole (config/master.d/vault.conf).
gitlab:
  host: gitlab.homelab.internal
  version: 19.7.0-ce.0
  apt_url: https://artifacts.homelab.internal/debian/gitlab-ce-remote
  # GitLab's package signing key (F6403F6544A38863DAA0B6E03F01618A51312F3F, expires 2028-02-06).
  apt_key_url: https://artifacts.homelab.internal/generic/gitlab-packages-remote/gitlab/gitlab-ce/gpgkey
  apt_key_sha256: sha256=003c0ca2fea61767f8c6de7a1c0f49fc88ea3c8db95e3cd1856b32ce9d876e0f
  oidc_issuer: https://auth.homelab.internal
  oidc_client_id: {{ salt['vault.read_secret']('secret/sso/gitlab', 'client_id') }}
  oidc_client_secret: {{ salt['vault.read_secret']('secret/sso/gitlab', 'client_secret') }}
  s3_endpoint: https://s3.homelab.internal
  s3_access_key: {{ salt['vault.read_secret']('secret/storage/gitlab', 'RUSTFS_ACCESS_KEY') }}
  s3_secret_key: {{ salt['vault.read_secret']('secret/storage/gitlab', 'RUSTFS_SECRET_KEY') }}
