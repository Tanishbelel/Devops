@echo off
REM FRRC Kubernetes Deploy Script for Windows PowerShell
REM Usage: deploy.ps1 [-namespace frrc] [-environment development]

param(
    [string]$namespace = "frrc",
    [string]$environment = "development"
)

Write-Host "=== FRRC Faculty Review App Kubernetes Deployment ===" -ForegroundColor Green
Write-Host "Namespace: $namespace"
Write-Host "Environment: $environment"
Write-Host ""

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# Step 1: Create namespace
Write-Host "📦 Creating namespace..."
kubectl apply -f "$scriptDir\k8s\namespace.yaml"

# Step 2: Create secrets and configs
Write-Host "🔐 Applying configuration and secrets..."
kubectl apply -f "$scriptDir\k8s\configmap.yaml"

# Step 3: Deploy applications
Write-Host "🚀 Deploying applications..."
kubectl apply -f "$scriptDir\k8s\deployment.yaml"
kubectl apply -f "$scriptDir\k8s\service.yaml"

# Step 4: Apply HPA
Write-Host "📈 Configuring auto-scaling..."
kubectl apply -f "$scriptDir\k8s\hpa.yaml"

# Step 5: Apply Ingress (optional)
if ($environment -eq "production") {
    Write-Host "🌐 Configuring Ingress..."
    kubectl apply -f "$scriptDir\k8s\ingress.yaml"
}

# Step 6: Wait for deployments
Write-Host "⏳ Waiting for deployments to be ready..."
kubectl rollout status deployment/frrc-backend -n $namespace --timeout=5m
kubectl rollout status deployment/frrc-frontend -n $namespace --timeout=5m

# Step 7: Display status
Write-Host ""
Write-Host "✅ Deployment complete!" -ForegroundColor Green
Write-Host ""
Write-Host "Pods:"
kubectl get pods -n $namespace
Write-Host ""
Write-Host "Services:"
kubectl get svc -n $namespace
Write-Host ""
Write-Host "📝 To access the application:" -ForegroundColor Yellow
Write-Host "   kubectl port-forward -n $namespace svc/frontend 8080:80"
Write-Host "   Then visit: http://localhost:8080"
Write-Host ""
Write-Host "📊 To monitor the deployment:" -ForegroundColor Yellow
Write-Host "   kubectl logs -n $namespace deployment/frrc-backend -f"
Write-Host "   kubectl logs -n $namespace deployment/frrc-frontend -f"
