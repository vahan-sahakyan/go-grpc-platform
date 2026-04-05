#!/bin/bash
set -euo pipefail

PROFILE="minikube"
RELEASE="grpc-platform"
NAMESPACE="grpc-platform"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=== go-grpc-platform Helm Deployment (minikube) ==="

# 1. Check prerequisites
for cmd in minikube kubectl docker helm; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "ERROR: $cmd is not installed."
    exit 1
  fi
done

# 2. Start minikube if not running
if ! minikube status -p "$PROFILE" 2>/dev/null | grep -q "Running"; then
  echo "Starting minikube (docker driver)..."
  minikube start -p "$PROFILE" --driver=docker
else
  echo "Minikube is already running."
fi

# 3. Build images inside minikube's Docker daemon
echo ""
echo "Building images inside minikube Docker..."
eval $(minikube -p "$PROFILE" docker-env)

echo "Building go-sso..."
docker build -t go-sso:latest "$SCRIPT_DIR/go-sso"

echo "Building go-url-shortener..."
docker build -t go-url-shortener:latest "$SCRIPT_DIR/go-url-shortener"

# 4. Create namespace if needed
kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -

# 5. Helm install/upgrade
echo ""
echo "Deploying with Helm..."
helm upgrade --install "$RELEASE" "$SCRIPT_DIR/helm/grpc-platform" \
  --namespace "$NAMESPACE" \
  --wait --timeout 2m

echo ""
echo "=== Deployment complete! ==="
echo ""
echo "Access the URL Shortener:"
echo "  minikube service ${RELEASE}-url-shortener -n $NAMESPACE -p $PROFILE"
echo ""
echo "Useful commands:"
echo "  kubectl get pods -n $NAMESPACE"
echo "  helm status $RELEASE -n $NAMESPACE"
echo "  helm uninstall $RELEASE -n $NAMESPACE"
