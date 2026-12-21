# Authoritative DNS for the internal zone, outside the cluster so names resolve while it is down.
# ExternalDNS (gitops) writes Gateway hostnames here over RFC2136, signed with the TSIG key from OpenBao.
knot:
  pkg.installed: []
  service.running:
    - enable: true
    - watch:
      - file: /etc/knot/knot.conf

/etc/knot/knot.conf:
  file.managed:
    - source: salt://dns/files/knot.conf.jinja
    - template: jinja
    - user: root
    - group: knot
    - mode: "0640"
    - require:
      - pkg: knot

# Seeded once: after that Knot owns the zone (ExternalDNS updates live in its journal).
/var/lib/knot/{{ pillar['dns']['zone'] }}.zone:
  file.managed:
    - source: salt://dns/files/zone.jinja
    - template: jinja
    - replace: false
    - user: knot
    - group: knot
    - mode: "0640"
    - require:
      - pkg: knot
    - require_in:
      - service: knot
