# AGENTS.md

Hosts outside the Kubernetes cluster: Salt states (`states/`), pillar (`pillar/`), Salt master config (`config/`)
and Flox environments per host role (`environments/`).

- Kubernetes nodes run Talos Linux (`iac`), never Salt or Flox.
- Keep Flox environments organized by machine role (`ops`, `salt`, `seal`), never by deployment stage (`dev`/`prod`).
- Roles installed from distribution packages (`gitlab`) pin the version in pillar and pull through Artifact Keeper.
- Versions in Flox come from the locked `nixpkgs` revision (`flox upgrade`), while team laptops use `mise.toml`.
- Secrets reach pillar only through OpenBao (`salt['vault.read_secret']`), never committed values.
- States target hosts by role grain (`roles:<role>`), never by hostname; host addresses come from the Salt mine.
- A new role needs its fixture pillar in `tests/pillar/` so `mise run check` and CI render it.
