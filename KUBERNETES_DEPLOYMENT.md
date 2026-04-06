# Kubernetes Deployment Guide

This guide walks you through deploying the Faculty Review App to a Kubernetes cluster.

## Prerequisites

- Kubernetes cluster (1.20+)
- `kubectl` CLI installed and configured
- Docker images pushed to a registry OR using local images with `imagePullPolicy: IfNotPresent`
- For Docker Desktop/Minikube: Docker images available locally

## Quick Start (Local Kubernetes)

### 1. Enable Kubernetes in Docker Desktop or Install Minikube

**Docker Desktop:**
```bash
# Settings → Kubernetes → Enable Kubernetes
```

**Minikube:**
```bash
minikube start --driver=docker
```

### 2. Build and Load Docker Images (Local Setup)

For Docker Desktop/Minikube, build images locally:

```bash
cd frrc-faculty-review-app

# Build backend image
docker build -t frrc-faculty-review-app-backend:latest ./backend

# Build frontend image
docker build -t frrc-faculty-review-app-frontend:latest ./frontend

# Load images into Minikube (if using Minikube)
minikube image load frrc-faculty-review-app-backend:latest
minikube image load frrc-faculty-review-app-frontend:latest
```

### 3. Deploy to Kubernetes

```bash
# Create namespace and deploy all resources
kubectl apply -f k8s/

# Verify all resources are created
kubectl get all -n frrc
kubectl get pvc -n frrc
```

### 4. Access the Application

#### For Docker Desktop:
```bash
# Port-forward to access
kubectl port-forward -n frrc svc/frontend 8080:80

# Open browser: http://localhost:8080
# Login: admin@faculty.local / admin123
```

#### For Minikube with NodePort Service:
```bash
# Get Minikube IP
minikube ip

# Get NodePort (default: 30080)
kubectl get svc frontend -n frrc

# Open browser: http://<minikube-ip>:30080
```

#### For Ingress (if available):
```bash
kubectl get ingress -n frrc

# Access via ingress IP/hostname
# Default: http://<ingress-ip>/
```

## Deployment Architecture

### Components

```
┌─────────────────────────────────────────────────────────┐
│                    Kubernetes Cluster                    │
├─────────────────────────────────────────────────────────┤
│ Namespace: frrc                                          │
│                                                          │
│  ┌──────────────────┐         ┌──────────────────┐     │
│  │   Frontend Pod   │         │   Backend Pod    │     │
│  │  (nginx:alpine)  │◄───────►│  (gunicorn)      │     │
│  │  Replicas: 2     │         │  Replicas: 1*    │     │
│  └──────────────────┘         └──────────────────┘     │
│         │                              │                │
│         │                              ▼                │
│         │                      ┌─────────────────┐     │
│         │                      │  PersistentVol  │     │
│         │   Service:frontend   │  (SQLite DB)    │     │
│         │   (NodePort:30080)   │  Storage: 1Gi   │     │
│         │                      └─────────────────┘     │
│         │                                               │
│    Service:backend                                      │
│    (ClusterIP:5000)                                     │
│                                                          │
│  ┌──────────────────────────────────────────────┐      │
│  │          Horizontal Pod Autoscaler           │      │
│  │  Frontend: 2-5 replicas (70% CPU, 80% Mem)  │      │
│  └──────────────────────────────────────────────┘      │
└─────────────────────────────────────────────────────────┘

* Backend limited to 1 replica due to SQLite single-write limitation
  For production, migrate to PostgreSQL and scale backend to 2-5 replicas
```

### Resource Requirements

- **Backend**: 256Mi memory, 200m CPU (requests); 512Mi memory, 500m CPU (limits)
- **Frontend**: 64Mi memory, 50m CPU (requests); 256Mi memory, 250m CPU (limits)
- **Database Storage**: 1Gi PersistentVolume (adjust as needed)

### Health Checks

- **Liveness Probe**: Backend checks `/health` endpoint every 20 seconds
- **Readiness Probe**: Backend checks `/health` every 10 seconds, Frontend checks `/` every 10 seconds

## Configuration

### ConfigMap

Edit `k8s/configmap.yaml` to modify:
- `FLASK_ENV`: production/development
- `PORT`: Flask port (default: 5000)
- `DATABASE_PATH`: Path to SQLite database (default: /app/data/faculties.db)

Example:
```yaml
data:
  FLASK_ENV: "production"
  PORT: "5000"
  DATABASE_PATH: "/app/data/faculties.db"
```

### Image Registry

For production, use a real registry (Docker Hub, ECR, GCR, etc.):

```yaml
# In k8s/deployment.yaml, update image references:
image: your-registry/frrc-faculty-review-app-backend:latest
image: your-registry/frrc-faculty-review-app-frontend:latest
imagePullPolicy: Always

# Add credentials in a separate imagePullSecret:
imagePullSecrets:
- name: registry-credentials
```

## Scaling

### Manual Scaling

```bash
# Scale backend (not recommended due to SQLite)
kubectl scale deployment frrc-backend --replicas=1 -n frrc

# Scale frontend
kubectl scale deployment frrc-frontend --replicas=3 -n frrc
```

### Automatic Scaling

Frontend automatically scales based on CPU (70%) and Memory (80%) utilization.

View HPA status:
```bash
kubectl get hpa -n frrc
kubectl describe hpa frrc-frontend-hpa -n frrc
```

## Database Persistence

SQLite database is stored in a PersistentVolume mounted at `/app/data/faculties.db`.

### Backup Database

```bash
# Copy database from pod
kubectl cp frrc/frrc-backend-xxx:/app/data/faculties.db ./faculties-backup.db -n frrc
```

### Restore Database

```bash
# Copy database into pod
kubectl cp faculties-backup.db frrc/frrc-backend-xxx:/app/data/faculties.db -n frrc
```

### View Database

```bash
# Access pod shell
kubectl exec -it deployment/frrc-backend -n frrc -- /bin/bash

# Query database
python3 -c "import sqlite3; c = sqlite3.connect('/app/data/faculties.db').cursor(); c.execute('SELECT COUNT(*) FROM faculties'); print(f'Faculties: {c.fetchone()[0]}')"
```

## Monitoring and Debugging

### View Pods

```bash
# List all pods in namespace
kubectl get pods -n frrc

# Watch pods in real-time
kubectl get pods -n frrc --watch
```

### View Logs

```bash
# Backend logs
kubectl logs -n frrc deployment/frrc-backend
kubectl logs -n frrc deployment/frrc-backend --follow

# Frontend logs
kubectl logs -n frrc deployment/frrc-frontend
kubectl logs -n frrc deployment/frrc-frontend --follow

# View logs from previous pod restart
kubectl logs -n frrc deployment/frrc-backend --previous
```

### Describe Resources

```bash
# Describe pod
kubectl describe pod -n frrc <pod-name>

# Describe deployment
kubectl describe deployment frrc-backend -n frrc

# Check events
kubectl get events -n frrc
```

### Port Forwarding

```bash
# Forward backend API
kubectl port-forward -n frrc svc/backend 5000:5000

# Then access: http://localhost:5000/api/faculties
```

### Execute Commands in Pod

```bash
# Open interactive shell
kubectl exec -it deployment/frrc-backend -n frrc -- /bin/bash

# Run single command
kubectl exec deployment/frrc-backend -n frrc -- python3 -c "import app; app.init_db()"
```

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status and events
kubectl describe pod <pod-name> -n frrc

# View logs for errors
kubectl logs <pod-name> -n frrc
```

### Database Issues

```bash
# Check if database exists and is accessible
kubectl exec deployment/frrc-backend -n frrc -- ls -la /app/data/

# Reinitialize database
kubectl exec deployment/frrc-backend -n frrc -- python3 -c "from app import init_db; init_db()"
```

### Image Pull Errors

```bash
# Check if images are available locally
docker images | grep frrc

# Rebuild and load images
docker build -t frrc-faculty-review-app-backend:latest ./backend
minikube image load frrc-faculty-review-app-backend:latest
```

### Service Not Accessible

```bash
# Check service exists
kubectl get svc -n frrc

# Check endpoints
kubectl get endpoints -n frrc

# Verify ingress (if using)
kubectl get ingress -n frrc
```

## Production Considerations

### 1. Database Migration

For production (multiple replicas), migrate from SQLite to PostgreSQL:

```bash
# Create PostgreSQL deployment in k8s
# Update DATABASE_PATH to PostgreSQL connection string
# Migrate data using migration script
```

### 2. Image Registry

Use a private registry:
- Docker Hub private repo
- Amazon ECR
- Google GCR
- Azure ACR
- GitLab/GitHub Container Registry

### 3. Secrets Management

Replace hardcoded credentials:
```bash
# Create secret for admin credentials
kubectl create secret generic frrc-admin-creds \
  --from-literal=email=admin@faculty.local \
  --from-literal=password=<secure-password> \
  -n frrc
```

### 4. TLS/SSL

Enable HTTPS via Ingress with cert-manager:
```bash
# Install cert-manager
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# Uncomment TLS section in k8s/ingress.yaml
```

### 5. Resource Quotas

Limit namespace resource usage:
```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: frrc-quota
  namespace: frrc
spec:
  hard:
    requests.memory: "1Gi"
    requests.cpu: "1"
    limits.memory: "2Gi"
    limits.cpu: "2"
    pods: "10"
```

### 6. Network Policies

Restrict traffic between pods:
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: frrc-network-policy
  namespace: frrc
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: ingress-nginx
  egress:
  - to:
    - namespaceSelector: {}
```

## Cleanup

```bash
# Delete all resources in namespace
kubectl delete namespace frrc

# Or delete individual resources
kubectl delete -f k8s/
```

## Next Steps

1. **Monitor**: Set up Prometheus + Grafana for metrics
2. **Logging**: Integrate ELK or Loki for centralized logging
3. **CI/CD**: Automate deployment with GitHub Actions or GitLab CI
4. **Backup**: Implement automated database backups
5. **Scaling**: Migrate to PostgreSQL for true horizontal scaling

## Support

For issues with:
- **Kubernetes**: Check official K8s docs (https://kubernetes.io/docs/)
- **Application**: Check backend logs: `kubectl logs -n frrc deployment/frrc-backend`
- **Deployment**: Verify all manifests in `k8s/` folder
