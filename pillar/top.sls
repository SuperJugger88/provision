base:
  '*':
    - mine
  'roles:dns':
    - match: grain
    - dns
  'roles:gitlab':
    - match: grain
    - gitlab
    - pki
