# AGENTS.md

Hosts outside the Kubernetes cluster: Salt states (`states/`) and Flox environments per host role (`environments/`).

- Kubernetes nodes run Talos Linux (`iac`), never Salt or Flox.
- Keep Flox environments organized by machine role (`ops`, `salt`), never by deployment stage (`dev`/`prod`).
- Versions in Flox come from the locked `nixpkgs` revision (`flox upgrade`), while team laptops use `mise.toml`.
