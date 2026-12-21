base:
  '*':
    - common
  'roles:dns':
    - match: grain
    - dns
  'roles:seal':
    - match: grain
    - seal
