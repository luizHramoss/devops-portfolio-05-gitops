# 0004 - Server-side apply for ArgoCD's own install manifest

## Status
Accepted

## Context
`kubectl apply -n argocd -f .../install.yaml` (the official, documented way
to install ArgoCD) failed partway through:

```
The CustomResourceDefinition "applicationsets.argoproj.io" is invalid:
metadata.annotations: Too long: may not be more than 262144 bytes
```

Client-side `kubectl apply` stores the full previous manifest in the
`kubectl.kubernetes.io/last-applied-configuration` annotation for 3-way
merge diffing on the next apply. The `applicationsets.argoproj.io` CRD's
schema is large enough that this annotation exceeds Kubernetes'
256KiB-per-annotation limit - not an ArgoCD bug, a known
`kubectl apply` limitation that shows up on sufficiently large CRDs.

## Decision
Install with `kubectl apply --server-side --force-conflicts` instead
(`scripts/bootstrap.sh`). Server-side apply doesn't use the
last-applied-configuration annotation at all - the API server tracks field
ownership itself. `--force-conflicts` was needed because the first
(failed) attempt had already client-side-applied some resources before
hitting the CRD error, and server-side apply refuses to silently take over
fields another manager already owns.

## Consequences
- This is specific to installing ArgoCD's own manifests, not something
  that affects the `Application` CRs themselves or anything ArgoCD
  reconciles day-to-day.
- Real lesson for interviews: `kubectl apply`'s default (client-side)
  strategy has a real, sharp size limit that gets hit in practice on large
  CRD bundles (cert-manager and other CRD-heavy operators have hit the
  same issue) - `--server-side` is worth defaulting to for any bulk
  manifest install, not just reached for after the fact.
