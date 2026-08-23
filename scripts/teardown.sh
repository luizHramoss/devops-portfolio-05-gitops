#!/usr/bin/env bash
# Removes ArgoCD and everything it manages (via the root Application's
# cascading delete), plus the out-of-band secrets bootstrap.sh created.
set -euo pipefail

command -v kubectl >/dev/null || { echo "kubectl not found in PATH"; exit 1; }

kubectl delete -n argocd application root --ignore-not-found --cascade=foreground
kubectl delete namespace argocd --ignore-not-found
kubectl -n digital-wallet delete secret wallet-secrets --ignore-not-found
kubectl -n monitoring delete secret grafana-admin-credentials --ignore-not-found
