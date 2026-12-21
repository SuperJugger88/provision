# Rendered on the Salt master, which reads OpenBao through its `salt-master` AppRole (config/master.d/vault.conf).
dns:
  zone: homelab.internal
  tsig_secret: {{ salt['vault.read_secret']('secret/dns/rfc2136', 'tsig_secret') }}
