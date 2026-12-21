# Seal OpenBao: holds only the transit key (`homelab-unseal`, created by iac) that auto-unseals the
# cluster OpenBao, so the unseal key never enters the cluster. Shamir-sealed itself: after a reboot,
# `bao operator unseal` here by hand; the cluster OpenBao keeps running meanwhile.
# The cluster reaches it as `openbao-seal.openbao.svc` (iac maps that Service to `sealAddress`), not through
# Knot DNS: the cluster OpenBao starts before Knot, which needs its TSIG key.
openbao:
  group.present:
    - system: true
  user.present:
    - system: true
    - gid: openbao
    - home: /var/lib/openbao
    - createhome: true
    - shell: /usr/sbin/nologin
    - require:
      - group: openbao

/var/lib/openbao/data:
  file.directory:
    - user: openbao
    - group: openbao
    - mode: "0700"
    - require:
      - user: openbao

/opt/flox/seal/.flox:
  file.recurse:
    - source: salt://environments/seal/.flox

/etc/openbao/tls/tls.key:
  x509.private_key_managed:
    - algo: ec
    - keysize: 256
    - makedirs: true
    - user: openbao
    - group: openbao
    - mode: "0600"
    - require:
      - user: openbao

# Self-signed on purpose: the internal CA lives in the cluster OpenBao this host unseals.
/etc/openbao/tls/tls.crt:
  x509.certificate_managed:
    - signing_private_key: /etc/openbao/tls/tls.key
    - CN: {{ grains['fqdn'] }}
    - subjectAltName: DNS:openbao-seal.openbao.svc, DNS:{{ grains['fqdn'] }}
    - basicConstraints: critical, CA:true
    - keyUsage: critical, digitalSignature, keyCertSign
    - extendedKeyUsage: serverAuth
    - days_valid: 3650
    - days_remaining: 90
    - user: openbao
    - group: openbao
    - mode: "0644"
    - require:
      - x509: /etc/openbao/tls/tls.key

/etc/openbao/seal.hcl:
  file.managed:
    - source: salt://seal/files/seal.hcl.jinja
    - template: jinja
    - context:
        fqdn: {{ grains['fqdn'] }}
    - user: root
    - group: openbao
    - mode: "0640"
    - require:
      - group: openbao

/etc/systemd/system/openbao-seal.service:
  file.managed:
    - source: salt://seal/files/openbao-seal.service
  module.run:
    - service.systemctl_reload: []
    - onchanges:
      - file: /etc/systemd/system/openbao-seal.service

openbao-seal:
  service.running:
    - enable: true
    - require:
      - file: /var/lib/openbao/data
    - watch:
      - file: /etc/openbao/seal.hcl
      - file: /etc/systemd/system/openbao-seal.service
      - file: /opt/flox/seal/.flox
      - x509: /etc/openbao/tls/tls.crt
