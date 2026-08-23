# DevOps Portfolio - Project 5: GitOps

[![Validate manifests](https://github.com/luizHramoss/devops-portfolio-05-gitops/actions/workflows/validate.yml/badge.svg)](https://github.com/luizHramoss/devops-portfolio-05-gitops/actions/workflows/validate.yml)

## Overview

This project replaces the manual `kubectl apply` / `helm upgrade` scripts
used in [Project 3](https://github.com/luizHramoss/devops-portfolio-03-docker-kubernetes)
and [Project 4](https://github.com/luizHramoss/devops-portfolio-04-observability-monitoring)
with ArgoCD: the cluster's desired state lives in those repos' git
history, and ArgoCD continuously reconciles the live `digital-wallet` kind
cluster to match it. It's the fifth project in a six-project DevOps
portfolio.

**Stack:** ArgoCD · app-of-apps pattern

## Architecture

```mermaid
graph TD
    Bootstrap["scripts/bootstrap.sh<br/>(the only manual step)"] -->|kubectl apply| RootApp

    subgraph "argocd namespace"
        RootApp["Application: root"]
        DW["Application: digital-wallet<br/>(sync-wave 0)"]
        MS["Application: monitoring-stack<br/>(sync-wave 0)"]
        MAC["Application: monitoring-app-config<br/>(sync-wave 1)"]
        RootApp -->|manages, from<br/>argocd/applications/| DW
        RootApp --> MS
        RootApp --> MAC
    end

    DW -->|syncs| DWRepo["devops-portfolio-03<br/>k8s/overlays/capstone"]
    MS -->|syncs Helm chart + values from| P4Repo["devops-portfolio-04<br/>helm/values*.yaml"]
    MAC -->|syncs| P4Manifests["devops-portfolio-04<br/>manifests/"]

    DWRepo -.->|applies to| DWns["digital-wallet namespace"]
    P4Repo -.->|applies to| Mns["monitoring namespace"]
    P4Manifests -.->|applies to, after<br/>monitoring-stack's CRDs exist| Mns
```

## Folder structure

```
argocd/
  root-app.yaml              # the one Application applied by hand - app-of-apps root
  applications/
    digital-wallet.yaml       # syncs devops-portfolio-03's capstone overlay (real GHCR images)
    monitoring-stack.yaml     # syncs the kube-prometheus-stack Helm chart + devops-portfolio-04's values
    monitoring-app-config.yaml # syncs devops-portfolio-04's ServiceMonitor/PrometheusRule/dashboard
scripts/
  bootstrap.sh                # installs ArgoCD, provisions out-of-band secrets, applies root-app.yaml
  teardown.sh
docs/adr/
```

## Setup

Prerequisites: the `digital-wallet` kind cluster from Project 3 already
running, `kubectl` on `PATH`. Nothing from Project 3/4's own scripts needs
to have been run first - `bootstrap.sh` provisions everything ArgoCD
needs from scratch (namespaces, secrets), and ArgoCD takes it from there.

```bash
./scripts/bootstrap.sh
```

This installs ArgoCD into the `argocd` namespace, creates the
`wallet-secrets` and `grafana-admin-credentials` Secrets (see
`docs/adr/0002-secrets-provisioned-out-of-band.md` - GitOps doesn't manage
these), and applies the single root `Application`. From that point on,
ArgoCD syncs everything else on its own, self-healing any manual drift.

```bash
kubectl -n argocd port-forward svc/argocd-server 8081:443
# open https://localhost:8081 (self-signed cert - browser will warn, that's expected)
# user: admin, password: kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d

kubectl -n argocd get applications -w
# watch root, digital-wallet, monitoring-stack, monitoring-app-config reach Synced/Healthy
```

Tear down with `./scripts/teardown.sh`.

## Design decisions

See `docs/adr/`:

- [0001 - ArgoCD over Flux](docs/adr/0001-argocd-over-flux.md)
- [0002 - Secrets provisioned out-of-band](docs/adr/0002-secrets-provisioned-out-of-band.md)
- [0003 - App-of-apps and sync waves](docs/adr/0003-app-of-apps-and-sync-waves.md)
- [0004 - Server-side apply for ArgoCD's own install manifest](docs/adr/0004-server-side-apply-for-argocd-install.md)
- [0005 - digital-wallet points at the capstone overlay](docs/adr/0005-digital-wallet-points-at-capstone-overlay.md)

## Status

- [x] ArgoCD installed via the official manifest (with `--server-side`,
      see ADR 0004), validated on the real `digital-wallet` kind cluster
- [x] App-of-apps: one root `Application` manages three child apps from
      `argocd/applications/`
- [x] `digital-wallet` app: adopts Project 3's already-running Deployments
      under ArgoCD management (not a from-scratch install) - a realistic
      "bring an existing app under GitOps" scenario, not just a clean-slate
      demo
- [x] `monitoring-stack` + `monitoring-app-config`: reinstalls Project 4's
      observability stack from scratch under ArgoCD, sync-wave ordered so
      the ServiceMonitor/PrometheusRule CRDs exist before the CRs that use
      them
- [ ] Real secrets management (External Secrets Operator, Sealed Secrets,
      or similar): not implemented - `scripts/bootstrap.sh`'s plain
      `kubectl create secret` is a documented stand-in, see ADR 0002
- [ ] Scoped `AppProject`s restricting source repos/destination
      namespaces per team: not implemented - everything lives under the
      `default` project, fine for a single-operator portfolio cluster

## Lessons learned

- **`kubectl apply`'s client-side annotation has a real, sharp size limit.**
  ArgoCD's own install manifest hit it - see ADR 0004. `--server-side` is
  the fix, and arguably should be the default for any CRD-heavy install.
- **Adopting an existing app under GitOps and installing one fresh are
  different exercises.** `digital-wallet` already had running Deployments
  from Project 3's manual script; `monitoring` had to be `helm uninstall`ed
  first so ArgoCD's own Helm-based `monitoring-stack` Application didn't
  fight over ownership of the same release name. Both are realistic
  GitOps onboarding scenarios, and they don't behave the same way.
- **CRD ordering is a real constraint, not just a theoretical one.**
  `ServiceMonitor`/`PrometheusRule` are custom resources the Prometheus
  Operator defines - applying them before the Operator's CRDs exist fails
  outright, hence the sync-wave split in ADR 0003, not just for
  demonstration's sake.

## Next project

[Project 6: Capstone](https://github.com/luizHramoss/devops-portfolio-06-capstone)
closes the loop between this project and Project 2's CI pipeline - the
`digital-wallet` Application above now points at Project 3's `capstone`
overlay, running the real images CI publishes to GHCR instead of a
locally-built path.
