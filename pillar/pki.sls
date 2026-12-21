# The internal root CA (`rootCaCert` of the iac platform stack), read from the master's copy.
pki:
  ca: {{ salt['file.read']('/etc/salt/homelab-internal-ca.pem') | yaml_dquote }}
