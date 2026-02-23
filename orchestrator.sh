#!/usr/bin/env bash

# Exit on error
set -e

# Configuration
MANIFESTS_DIR="manifests"
KUBE_CONFIG="./k3s_share/k3s-config"

# Helper function to check for dependencies
check_dep() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Error: $1 is not installed."
    exit 1
  fi
}

create_infra() {
  check_dep vagrant
  if [ -f "Vagrantfile" ]; then
    vagrant up
    echo "Cluster created."
  else
    echo "Error: Vagrantfile not found."
    exit 1
  fi
}

setup_kubeconfig() {
  if [ -f "$KUBE_CONFIG" ]; then
    # Using export instead of cp to avoid overwriting user's global config
    cp $KUBE_CONFIG  ~/.kube/config
  else
    echo "Error: Kubernetes config not found at $KUBE_CONFIG. Did you run 'create' first?"
    exit 1
  fi
}

start_infra() {
  check_dep kubectl
  setup_kubeconfig

  echo "Applying secrets and cofigs..."
  kubectl apply -f "$MANIFESTS_DIR/api-gateway-secret.yaml" \
                -f "$MANIFESTS_DIR/billing-app-secret.yaml" \
                -f "$MANIFESTS_DIR/billing-database-secret.yaml" \
                -f "$MANIFESTS_DIR/inventory-app-secret.yaml" \
                -f "$MANIFESTS_DIR/inventory-database-secret.yaml" \
                -f "$MANIFESTS_DIR/rabbitmq-secret.yaml"\
                -f "$MANIFESTS_DIR/crud-configmap.yaml"

  echo "Deploying databases and message broker..."
  kubectl apply -f "$MANIFESTS_DIR/billing-database.yaml" \
                -f "$MANIFESTS_DIR/inventory-database.yaml" \
                -f "$MANIFESTS_DIR/rabbitmq.yaml"

  echo "Waiting for databases to be ready..."

  sleep 120

  echo "Deploying applications and HPA..."
  kubectl apply -f "$MANIFESTS_DIR/api-gateway.yaml" \
                -f "$MANIFESTS_DIR/billing-app.yaml" \
                -f "$MANIFESTS_DIR/inventory-app.yaml" \
                -f "$MANIFESTS_DIR/hpa.yaml"

  echo "Cluster started successfully."
  echo "Note: it may take time for all apps to be in ready state, it may depend on your internet connectivity or memory but keep checking till all the apps are in a ready state"
}

stop_infra() {
  check_dep vagrant
  vagrant suspend
  echo "Cluster suspended."
}

resume_infra() {
  check_dep vagrant
  vagrant resume
  echo "Cluster resumed."
}

case "$1" in
  create)
    create_infra
    ;;
  start)
    start_infra
    ;;
  stop)
    stop_infra
    ;;
  resume)
    resume_infra
    ;;
  *)
    echo "Usage: $0 {create|start|stop|resume}"
    exit 1
    ;;
esac
