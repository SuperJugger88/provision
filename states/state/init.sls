# Pulumi state of `iac`: single-node RustFS outside the cluster `iac` builds, so a lost cluster never takes
# its own rebuild instructions with it. Secrets inside the state are encrypted by the transit key
# `homelab-pulumi` on the seal OpenBao (`iac/Pulumi.yaml` secretsprovider), never by this host.
rustfs:
  group.present:
    - system: true
  user.present:
    - system: true
    - gid: rustfs
    - home: /var/lib/rustfs
    - createhome: true
    - shell: /usr/sbin/nologin
    - require:
      - group: rustfs

/var/lib/rustfs/data:
  file.directory:
    - user: rustfs
    - group: rustfs
    - mode: "0700"
    - require:
      - user: rustfs

/opt/flox/state/.flox:
  file.recurse:
    - source: salt://environments/state/.flox

# Generated once on the host and never replaced; operators read it from here for `pulumi login`.
/etc/rustfs/credentials:
  file.managed:
    - makedirs: true
    - replace: false
    - user: root
    - group: rustfs
    - mode: "0640"
    - contents: |
        RUSTFS_ACCESS_KEY=pulumi
        RUSTFS_SECRET_KEY={{ salt['random.get_str'](40, punctuation=False) }}
    - require:
      - group: rustfs

/etc/rustfs/tls/rustfs_key.pem:
  x509.private_key_managed:
    - algo: ec
    - keysize: 256
    - makedirs: true
    - user: rustfs
    - group: rustfs
    - mode: "0600"
    - require:
      - user: rustfs

# Self-signed: the internal CA lives in the cluster this state rebuilds.
/etc/rustfs/tls/rustfs_cert.pem:
  x509.certificate_managed:
    - signing_private_key: /etc/rustfs/tls/rustfs_key.pem
    - CN: {{ grains['fqdn'] }}
    - subjectAltName: DNS:{{ grains['fqdn'] }}
    - basicConstraints: critical, CA:true
    - keyUsage: critical, digitalSignature, keyCertSign
    - extendedKeyUsage: serverAuth
    - days_valid: 3650
    - days_remaining: 90
    - user: rustfs
    - group: rustfs
    - mode: "0644"
    - require:
      - x509: /etc/rustfs/tls/rustfs_key.pem

/etc/systemd/system/rustfs-state.service:
  file.managed:
    - source: salt://state/files/rustfs-state.service
  module.run:
    - service.systemctl_reload: []
    - onchanges:
      - file: /etc/systemd/system/rustfs-state.service

rustfs-state:
  service.running:
    - enable: true
    - require:
      - file: /var/lib/rustfs/data
    - watch:
      - file: /etc/rustfs/credentials
      - file: /etc/systemd/system/rustfs-state.service
      - file: /opt/flox/state/.flox
      - x509: /etc/rustfs/tls/rustfs_cert.pem
