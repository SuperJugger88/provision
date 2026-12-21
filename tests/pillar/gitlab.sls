gitlab:
  host: gitlab.homelab.internal
  version: 19.7.0-ce.0
  apt_url: https://artifacts.example/debian/gitlab-ce-remote
  apt_key_url: https://artifacts.example/generic/gitlab-packages-remote/gitlab/gitlab-ce/gpgkey
  apt_key_sha256: sha256=0000000000000000000000000000000000000000000000000000000000000000
  oidc_issuer: https://auth.example
  oidc_client_id: not-a-secret
  oidc_client_secret: not-a-secret
  s3_endpoint: https://s3.example
  s3_access_key: not-a-secret
  s3_secret_key: not-a-secret
