# AGENTS.md

Hosts outside the Kubernetes cluster: Salt states (`states/`), pillar (`pillar/`), Salt master config (`config/`)
and Flox environments per host role (`environments/`).

- Kubernetes nodes run Talos Linux (`iac`), never Salt or Flox.
- Keep Flox environments organized by machine role (`ops`, `salt`, `seal`), never by deployment stage (`dev`/`prod`).
- Versions in Flox come from the locked `nixpkgs` revision (`flox upgrade`), while team laptops use `mise.toml`.
- Secrets reach pillar only through OpenBao (`salt['vault.read_secret']`), never committed values.
- States target hosts by role grain (`roles:<role>`), never by hostname.
