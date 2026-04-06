# Kubernetes Deployment Script for Windows PowerShell
# Usage: .\k8s-deploy.ps1 -Command deploy|delete|logs|port-forward|status

param(
    [Parameter(Mandatory = $false)]
    [ValidateSet('deploy', 'delete', 'logs', 'port-forward', 'status', 'help')]
    [string]$Command = 'help',
    
    [Parameter(Mandatory = $false)]
    [string]$Service = 'backend',
    
    [Parameter(Mandatory = $false)]
    [int]$Port = 8080
)

$Namespace = "frrc"
$BackendImage = "frrc-faculty-review-app-backend:latest"
$FrontendImage = "frrc-faculty-review-app-frontend:latest"

# Helper functions
function Write-Success {
    param([string]$Message)
    Write-Host "[✓] $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "[!] $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "[✗] $Message" -ForegroundColor Red
}

function Deploy {
    Write-Success "Building Docker images..."
    docker build -t $BackendImage ./backend
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Backend build failed"
        return
    }
    
    docker build -t $FrontendImage ./frontend
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Frontend build failed"
        return
    }
    
    Write-Success "Creating namespace..."
    kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f -
    
    Write-Success "Deploying to Kubernetes..."
    kubectl apply -f k8s/
    
    Write-Success "Waiting for pods to be ready (max 5 minutes)..."
    kubectl wait --for=condition=ready pod `
        -l app=frrc-backend `
        -n $Namespace `
        --timeout=300s 2>$null | Out-Null
    
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Backend pod not ready yet (might still be starting)"
    }
    
    kubectl wait --for=condition=ready pod `
        -l app=frrc-frontend `
        -n $Namespace `
        --timeout=300s 2>$null | Out-Null
    
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Frontend pod not ready yet (might still be starting)"
    }
    
    Write-Success "Deployment complete!"
    Write-Warning "Default credentials: admin@faculty.local / admin123"
    Write-Host ""
    Write-Success "To access the application:"
    Write-Host "  1. Run: kubectl port-forward -n $Namespace svc/frontend 8080:80"
    Write-Host "  2. Open browser: http://localhost:8080"
    Write-Host ""
}

function Delete {
    Write-Warning "This will delete all resources in namespace '$Namespace'"
    $confirm = Read-Host "Are you sure? (yes/no)"
    
    if ($confirm -eq "yes") {
        kubectl delete namespace $Namespace
        Write-Success "Namespace deleted"
    }
    else {
        Write-Warning "Deletion cancelled"
    }
}

function ShowLogs {
    param([string]$ServiceName = "backend")
    
    $deployment = "frrc-$ServiceName"
    Write-Success "Showing logs for $deployment..."
    Write-Host ""
    
    kubectl logs -n $Namespace deployment/$deployment -f
}

function PortForward {
    param(
        [string]$ServiceName = "frontend",
        [int]$LocalPort = 8080
    )
    
    $remotePort = 80
    if ($ServiceName -eq "backend") {
        $remotePort = 5000
    }
    
    Write-Success "Port forwarding: http://localhost:$LocalPort -> $ServiceName`:$remotePort"
    Write-Host ""
    Write-Host "Press Ctrl+C to stop port forwarding"
    Write-Host ""
    
    kubectl port-forward -n $Namespace svc/$ServiceName $LocalPort`:$remotePort
}

function Status {
    Write-Success "Namespace: $Namespace"
    Write-Host ""
    Write-Host "Pods:" -ForegroundColor Cyan
    kubectl get pods -n $Namespace
    Write-Host ""
    
    Write-Host "Services:" -ForegroundColor Cyan
    kubectl get svc -n $Namespace
    Write-Host ""
    
    Write-Host "Persistent Volumes:" -ForegroundColor Cyan
    kubectl get pvc -n $Namespace
    Write-Host ""
    
    Write-Host "Deployments:" -ForegroundColor Cyan
    kubectl get deployments -n $Namespace
}

function Help {
    Write-Host "Kubernetes Deployment Script" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Usage: .\k8s-deploy.ps1 -Command <command> [options]" -ForegroundColor White
    Write-Host ""
    Write-Host "Commands:" -ForegroundColor Cyan
    Write-Host "  deploy              Deploy application to Kubernetes"
    Write-Host "  delete              Delete complete deployment"
    Write-Host "  status              Show deployment status"
    Write-Host "  logs                Show pod logs"
    Write-Host "  port-forward        Port forward to service"
    Write-Host "  help                Show this help message"
    Write-Host ""
    Write-Host "Examples:" -ForegroundColor Cyan
    Write-Host "  .\k8s-deploy.ps1 -Command deploy"
    Write-Host "  .\k8s-deploy.ps1 -Command logs -Service backend"
    Write-Host "  .\k8s-deploy.ps1 -Command logs -Service frontend"
    Write-Host "  .\k8s-deploy.ps1 -Command port-forward -Service frontend -Port 8080"
    Write-Host "  .\k8s-deploy.ps1 -Command port-forward -Service backend -Port 5000"
    Write-Host "  .\k8s-deploy.ps1 -Command status"
    Write-Host "  .\k8s-deploy.ps1 -Command delete"
}

# Main execution
switch ($Command) {
    'deploy' {
        Deploy
    }
    'delete' {
        Delete
    }
    'logs' {
        ShowLogs -ServiceName $Service
    }
    'port-forward' {
        PortForward -ServiceName $Service -LocalPort $Port
    }
    'status' {
        Status
    }
    'help' {
        Help
    }
    default {
        Help
    }
}
