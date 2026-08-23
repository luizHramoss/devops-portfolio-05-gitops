# 0001 - ArgoCD over Flux

## Status
Accepted

## Context
Both ArgoCD and Flux are mainstream GitOps tools for Kubernetes and both
would satisfy this project's actual requirement (declaratively sync
Project 3's app manifests and Project 4's observability stack from git).
Had to pick one.

## Decision
Use ArgoCD.

## Consequences
- ArgoCD ships a web UI showing sync/health status per Application out of
  the box - useful for a portfolio project where being able to *show*
  the system working (screenshots, a live demo) matters as much as the
  YAML itself. Flux is CLI/CRD-first and would need a separate UI
  (Weave GitOps, or Flux's own newer UI) for the same effect.
- ArgoCD's `Application` CRD and the "app of apps" pattern used here
  (`argocd/root-app.yaml` -> `argocd/applications/*.yaml`) is one of the
  most commonly referenced GitOps patterns in job postings/interviews for
  this stack - a deliberate choice to build recognizable, transferable
  experience, not just "a GitOps tool, any GitOps tool."
- Flux's kustomize-controller and helm-controller are arguably a closer
  philosophical fit to how Project 3 (Kustomize) and Project 4 (Helm) are
  each already structured - ArgoCD's multi-source `Application` (used in
  `monitoring-stack.yaml` to combine a Helm chart with git-sourced values
  files) is a reasonable but less common pattern by comparison. Worth
  knowing Flux exists as a real alternative with different tradeoffs, not
  a strictly worse choice.
