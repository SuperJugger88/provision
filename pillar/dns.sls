# Rendered on the Salt master, which reads OpenBao through its `salt-master` AppRole (config/master.d/vault.conf).
dns:
  zone: homelab.internal
  tsig_secret: {{ salt['vault.read_secret']('secret/dns/rfc2136', 'tsig_secret') }}
  # Off-cluster services, <name>.<zone> -> addresses of the minions with grain role <role> (Salt mine).
  # Each is its own zone, wholly owned by Salt; ExternalDNS keeps the parent zone.
  hosts:
    gitlab: gitlab
