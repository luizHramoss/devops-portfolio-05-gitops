# 0005 - digital-wallet Application points at the capstone overlay

## Status
Accepted

## Context
Until now, the `digital-wallet` Application synced
`devops-portfolio-03`'s `k8s/overlays/gitops` - functionally correct, but
running `api-wallet:k8s` / `front-wallet:k8s`, images built locally by
Project 3's own `scripts/deploy-local.sh` and `kind load docker-image`-ed
in. That means the cluster this project manages was never actually running
what `devops-portfolio-02`'s CI builds, scans with Trivy, and publishes to
GHCR - two halves of the same portfolio that never touched each other.

## Decision
Point `argocd/applications/digital-wallet.yaml` at
`k8s/overlays/capstone` instead - the overlay added for the Project 6
capstone that swaps in `ghcr.io/luizhramoss/api-wallet:latest` /
`.../front-wallet:latest` with `imagePullPolicy: Always`.

## Consequences
- This is the concrete point where Projects 2 through 5 actually connect:
  a CI push to GHCR (Project 2) becomes visible in the running cluster
  (Projects 3-5) on the next pod restart, with no manual rebuild step.
- `:latest` is a mutable tag - not the purest GitOps practice (the git
  state doesn't pin an exact, reproducible version), but a deliberate
  scope tradeoff over standing up Argo CD Image Updater or a CI-driven
  "bump the tag in git" step, given this project's size. Documented as a
  known simplification, not an oversight.
- Confirmed the switch didn't break anything running: after the sync, the
  Ingress kept serving the frontend and API docs correctly, and
  Prometheus kept scraping `api-wallet`'s `/api/metrics` target
  successfully - the pod identities changed (new images) but the
  contract (Services, Ingress paths, metrics endpoint) didn't.
