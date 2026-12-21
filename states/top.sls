base:
  '*':
    - common
  'roles:dns':
    - match: grain
    - dns
  'roles:seal':
    - match: grain
    - seal
  'roles:state':
    - match: grain
    - state
  'roles:gitlab':
    - match: grain
    - gitlab
