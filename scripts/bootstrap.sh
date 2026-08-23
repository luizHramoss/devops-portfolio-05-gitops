#!/usr/bin/env bash
# Installs ArgoCD into whatever cluster kubectl is currently pointed at
# (the `digital-wallet` kind cluster from devops-portfolio-03, by
# default), provisions the Secrets that GitOps deliberately does not
# manage (see docs/adr/0002-secrets-provisioned-out-of-band.md), and
# applies the single root Application - ArgoCD takes over from there via
# the app-of-apps pattern. Idempotent: safe to re-run.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

command -v kubectl >/dev/null || { echo "kubectl not found in PATH"; exit 1; }

echo "==> Installing ArgoCD"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd rollout status deployment/argocd-server --timeout=180s
kubectl -n argocd rollout status deployment/argocd-repo-server --timeout=180s

echo "==> Provisioning out-of-band secrets (see docs/adr/0002)"

kubectl create namespace digital-wallet --dry-run=client -o yaml | kubectl apply -f -
if ! kubectl -n digital-wallet get secret wallet-secrets >/dev/null 2>&1; then
  APP_KEY="base64:$(openssl rand -base64 32)"
  DB_PASSWORD="wallet_$(openssl rand -hex 12)"
  kubectl -n digital-wallet create secret generic wallet-secrets \
    --from-literal=APP_KEY="$APP_KEY" \
    --from-literal=DB_PASSWORD="$DB_PASSWORD"
  echo "    created wallet-secrets (digital-wallet namespace)"
else
  echo "    wallet-secrets already exists, leaving it alone"
fi

kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
if ! kubectl -n monitoring get secret grafana-admin-credentials >/dev/null 2>&1; then
  GRAFANA_PASSWORD="grafana_$(openssl rand -hex 12)"
  kubectl -n monitoring create secret generic grafana-admin-credentials \
    --from-literal=admin-user=admin \
    --from-literal=admin-password="$GRAFANA_PASSWORD"
  echo "    created grafana-admin-credentials (monitoring namespace) - password: $GRAFANA_PASSWORD"
else
  echo "    grafana-admin-credentials already exists, leaving it alone"
fi

echo "==> Applying the root Application (app of apps)"
kubectl apply -f "$REPO_ROOT/argocd/root-app.yaml"

echo ""
echo "Done. ArgoCD's own initial admin password:"
echo "  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo"
echo ""
echo "Port-forward the ArgoCD UI with:"
echo "  kubectl -n argocd port-forward svc/argocd-server 8081:443"
echo "Then open https://localhost:8081 (self-signed cert, user: admin)"
echo ""
echo "Watch the child Applications sync with:"
echo "  kubectl -n argocd get applications -w"
