# 0002 - Secrets provisioned out-of-band, never through GitOps

## Status
Accepted

## Context
Project 3's `overlays/local` and Project 4's manual `scripts/install.sh`
both source secrets (the `wallet-secrets` Secret, the Grafana admin
password) from local, gitignored files (`secrets.env`, `secrets.yaml`).
A GitOps tool only ever applies what's committed to git - there is no
gitignored file for it to read, and committing real secrets in plaintext
to a public portfolio repo obviously isn't an option either.

## Decision
- Project 3 gained a `k8s/overlays/gitops` overlay with no
  `secretGenerator` at all (`luizHramoss/devops-portfolio-03-docker-kubernetes#1`).
- Project 4 gained `helm/values-gitops.yaml`, pointing Grafana at
  `grafana.admin.existingSecret` instead of a plaintext password
  (`luizHramoss/devops-portfolio-04-observability-monitoring#1`).
- Both referenced Secrets (`wallet-secrets` in `digital-wallet`,
  `grafana-admin-credentials` in `monitoring`) are created by
  `scripts/bootstrap.sh` here, **before** the root Application is applied -
  a one-time, manual, out-of-band step, not something ArgoCD ever syncs
  or manages.

## Consequences
- This is the honest, standard answer for "how does GitOps handle
  secrets" at this level of tooling: it mostly doesn't, by design, and
  real setups solve it with something else layered on top - Sealed
  Secrets, External Secrets Operator, SOPS + a KMS, or a vault
  integration. None of those are implemented here; `bootstrap.sh`'s
  plain `kubectl create secret` is a stand-in that keeps the
  demonstration runnable without pretending GitOps solves secret
  management on its own.
- If `bootstrap.sh` is re-run, it leaves existing secrets alone rather
  than rotating them - intentional, so ArgoCD's `selfHeal` never fights a
  human who rotated a secret by hand out-of-band, which is exactly the
  operational model this ADR describes.
- A real next step, if this project continues, would be swapping the
  bootstrap step for External Secrets Operator (pulling from a real
  secrets backend) rather than a local script - noted as a documented gap
  in the README, not implemented here.
