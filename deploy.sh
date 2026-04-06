#!/bin/bash
# FRRC Kubernetes Deployment Script
# Usage: ./deploy.sh [namespace] [environment]

set -e

NAMESPACE="${1:-frrc}"
ENVIRONMENT="${2:-development}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== FRRC Faculty Review App Kubernetes Deployment ==="
echo "Namespace: $NAMESPACE"
echo "Environment: $ENVIRONMENT"
echo ""

# Step 1: Create namespace
echo "📦 Creating namespace..."
kubectl apply -f "$SCRIPT_DIR/k8s/namespace.yaml"

# Step 2: Create secrets and configs
echo "🔐 Applying configuration and secrets..."
kubectl apply -f "$SCRIPT_DIR/k8s/configmap.yaml"

# Step 3: Deploy applications
echo "🚀 Deploying applications..."
kubectl apply -f "$SCRIPT_DIR/k8s/deployment.yaml"
kubectl apply -f "$SCRIPT_DIR/k8s/service.yaml"

# Step 4: Apply HPA
echo "📈 Configuring auto-scaling..."
kubectl apply -f "$SCRIPT_DIR/k8s/hpa.yaml"

# Step 5: Apply Ingress (optional)
if [ "$ENVIRONMENT" = "production" ]; then
    echo "🌐 Configuring Ingress..."
    kubectl apply -f "$SCRIPT_DIR/k8s/ingress.yaml"
fi

# Step 6: Wait for deployments
echo "⏳ Waiting for deployments to be ready..."
kubectl rollout status deployment/frrc-backend -n $NAMESPACE --timeout=5m
kubectl rollout status deployment/frrc-frontend -n $NAMESPACE --timeout=5m

# Step 7: Display status
echo ""
echo "✅ Deployment complete!"
echo ""
echo "Pods:"
kubectl get pods -n $NAMESPACE
echo ""
echo "Services:"
kubectl get svc -n $NAMESPACE
echo ""
echo "📝 To access the application:"
echo "   kubectl port-forward -n $NAMESPACE svc/frontend 8080:80"
echo "   Then visit: http://localhost:8080"
echo ""
echo "📊 To monitor the deployment:"
echo "   kubectl logs -n $NAMESPACE deployment/frrc-backend -f"
echo "   kubectl logs -n $NAMESPACE deployment/frrc-frontend -f"
echo ""
