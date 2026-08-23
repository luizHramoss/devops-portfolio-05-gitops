# 0003 - App-of-apps with sync waves for the monitoring CRD ordering

## Status
Accepted

## Context
Three things needed to be under GitOps management (`digital-wallet`,
`monitoring-stack`, `monitoring-app-config`), and applying three separate
`Application` objects by hand defeats a lot of the point of GitOps -
onboarding a fourth app later should mean "add a file to this repo," not
"remember to also run another `kubectl apply` command." Separately,
`monitoring-app-config` creates `ServiceMonitor`/`PrometheusRule` custom
resources that only exist because `monitoring-stack` installs the
Prometheus Operator's CRDs - applying them in the wrong order would fail.

## Decision
- One root `Application` (`argocd/root-app.yaml`), applied manually via
  `scripts/bootstrap.sh`, whose source is the `argocd/applications/`
  folder in this same repo. ArgoCD then manages the three child
  `Application` objects it finds there - the standard "app of apps"
  pattern.
- `monitoring-stack` and `digital-wallet` are annotated
  `argocd.argoproj.io/sync-wave: "0"`, `monitoring-app-config` is
  `"1"` - ArgoCD syncs lower waves first and waits for them to be healthy
  before moving to the next, guaranteeing the CRDs exist before the CRs
  that depend on them are applied.

## Consequences
- Adding a new managed app later is genuinely just "commit a new file
  under `argocd/applications/`" - no imperative step required, which is
  the actual value GitOps is supposed to provide over a deploy script.
- Sync waves are a blunt tool: they order *when ArgoCD starts syncing*
  each wave, not a guarantee the previous wave's resources are fully
  *ready* (only that ArgoCD considers them "Synced"/healthy per its own
  health checks) - correct for CRDs (which exist as soon as the apply
  succeeds) but wouldn't be sufficient ordering logic for, say, "wait for
  a database to accept connections."
- All three apps live under the `default` AppProject with no restrictions
  on source repos or destination namespaces - fine for a single-operator
  portfolio cluster, not how a multi-team real deployment would scope
  `AppProject`s. Documented as a known simplification, not implemented.
