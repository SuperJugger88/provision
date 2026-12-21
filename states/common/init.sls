# Baseline kernel parameters for off-cluster hosts (storage, registries, OpenSearch-backed services).
vm.max_map_count:
  sysctl.present:
    - value: 262144

fs.inotify.max_user_watches:
  sysctl.present:
    - value: 524288
