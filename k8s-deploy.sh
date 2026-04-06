#!/bin/bash

# Kubernetes Deployment Script
# Usage: ./k8s-deploy.sh [deploy|delete|logs|port-forward]

set -e

NAMESPACE="frrc"
BACKEND_IMAGE="frrc-faculty-review-app-backend:latest"
FRONTEND_IMAGE="frrc-faculty-review-app-frontend:latest"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

print_step() {
    echo -e "${GREEN}[*]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_error() {
    echo -e "${RED}[x]${NC} $1"
}

deploy() {
    print_step "Building Docker images..."
    docker build -t $BACKEND_IMAGE ./backend
    docker build -t $FRONTEND_IMAGE ./frontend
    
    print_step "Loading images into cluster..."
    # Uncomment for Minikube
    # minikube image load $BACKEND_IMAGE
    # minikube image load $FRONTEND_IMAGE
    
    print_step "Creating namespace..."
    kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
    
    print_step "Deploying to Kubernetes..."
    kubectl apply -f k8s/
    
    print_step "Waiting for pods to be ready..."
    kubectl wait --for=condition=ready pod \
        -l app=frrc-backend \
        -n $NAMESPACE \
        --timeout=300s || print_warn "Backend pod not ready yet"
    
    kubectl wait --for=condition=ready pod \
        -l app=frrc-frontend \
        -n $NAMESPACE \
        --timeout=300s || print_warn "Frontend pod not ready yet"
    
    print_step "Deployment complete!"
    print_warn "Default credentials: admin@faculty.local / admin123"
    print_step "Access the application:"
    echo "  Docker Desktop: kubectl port-forward -n $NAMESPACE svc/frontend 8080:80"
    echo "  Then open: http://localhost:8080"
    echo ""
    echo "  Minikube: minikube service frontend -n $NAMESPACE"
}

delete() {
    print_warn "Deleting all resources in namespace $NAMESPACE..."
    read -p "Are you sure? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        kubectl delete namespace $NAMESPACE
        print_step "Namespace deleted"
    else
        print_warn "Deletion cancelled"
    fi
}

show_logs() {
    SERVICE=${1:-backend}
    if [ "$SERVICE" = "backend" ]; then
        print_step "Backend logs:"
        kubectl logs -n $NAMESPACE deployment/frrc-backend -f
    elif [ "$SERVICE" = "frontend" ]; then
        print_step "Frontend logs:"
        kubectl logs -n $NAMESPACE deployment/frrc-frontend -f
    else
        print_error "Unknown service: $SERVICE"
        echo "Usage: $0 logs [backend|frontend]"
        exit 1
    fi
}

port_forward() {
    SERVICE=${1:-frontend}
    LOCAL_PORT=${2:-8080}
    REMOTE_PORT=80
    
    if [ "$SERVICE" = "backend" ]; then
        REMOTE_PORT=5000
    fi
    
    print_step "Port forwarding: http://localhost:$LOCAL_PORT -> $SERVICE:$REMOTE_PORT"
    kubectl port-forward -n $NAMESPACE svc/$SERVICE $LOCAL_PORT:$REMOTE_PORT
}

status() {
    print_step "Namespace: $NAMESPACE"
    echo ""
    echo "Pods:"
    kubectl get pods -n $NAMESPACE
    echo ""
    echo "Services:"
    kubectl get svc -n $NAMESPACE
    echo ""
    echo "Persistent Volumes:"
    kubectl get pvc -n $NAMESPACE
    echo ""
    echo "Deployments:"
    kubectl get deployments -n $NAMESPACE
}

help() {
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  deploy              Deploy application to Kubernetes"
    echo "  delete              Delete complete deployment"
    echo "  status              Show deployment status"
    echo "  logs [backend|frontend]  Show pod logs"
    echo "  port-forward [service] [port]  Port forward to service"
    echo "  help                Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 deploy"
    echo "  $0 logs backend"
    echo "  $0 port-forward frontend 8080"
}

# Main
if [ $# -eq 0 ]; then
    help
    exit 0
fi

case "$1" in
    deploy)
        deploy
        ;;
    delete)
        delete
        ;;
    logs)
        show_logs "$2"
        ;;
    port-forward)
        port_forward "$2" "$3"
        ;;
    status)
        status
        ;;
    help)
        help
        ;;
    *)
        print_error "Unknown command: $1"
        help
        exit 1
        ;;
esac
