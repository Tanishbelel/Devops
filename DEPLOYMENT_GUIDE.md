# FRRC Faculty Review App - Complete Deployment Guide

## Project Overview

**FRRC** (Faculty Review Collaborative) is a minimal anonymous faculty review application where:
- Admins can import/manage faculty data (name, subject, year, specializations)
- Students can anonymously rate and comment on teachers
- 5-star rating system with personalized feedback

**Tech Stack:**
- Backend: Python Flask + Firebase Realtime Database
- Frontend: Vanilla JavaScript + Firebase Auth
- Deployment: Docker + Kubernetes
- Architecture: Microservices (Backend + Frontend)

## Project Structure

```
frrc-faculty-review-app/
├── backend/
│   ├── app.py                 # Flask application
│   ├── requirements.txt       # Python dependencies
│   ├── firebase-config.json   # Firebase credentials
│   ├── Dockerfile            # Backend Docker image
│   └── .env.example          # Environment variables
├── frontend/
│   ├── index.html            # Main HTML
│   ├── app.js                # Application logic
│   ├── style.css             # Styling
│   ├── firebase-config.js    # Firebase config
│   ├── nginx.conf            # Nginx configuration
│   ├── Dockerfile            # Frontend Docker image
│   └── package.json          # Dependencies (optional)
├── k8s/
│   ├── namespace.yaml        # Kubernetes namespace
│   ├── configmap.yaml        # Configuration & secrets
│   ├── deployment.yaml       # Pod deployments
│   ├── service.yaml          # Kubernetes services
│   ├── ingress.yaml          # Ingress rules
│   └── hpa.yaml              # Auto-scaling config
└── docker-compose.yml        # Local development setup
```

---

## Step 1: Prerequisites Setup

### Required Tools

```powershell
# 1. Install Docker Desktop (includes Docker Compose)
# Download from: https://www.docker.com/products/docker-desktop
# Enable Kubernetes in Docker Desktop settings

# 2. Verify installations
docker --version
docker-compose --version
kubectl version --client

# 3. For local testing, enable Kubernetes in Docker Desktop:
# Settings → Kubernetes → Enable Kubernetes ✓
```


---

## Step 2: Local Development with Docker Compose

### Build and Run Locally

```powershell
# 1. Navigate to project directory
cd 'c:\Users\Tanish\OneDrive\Desktop\Devops Proj\frrc-faculty-review-app'

# 2. Create .env file for Docker Compose
echo "FIREBASE_DB_URL=https://your-project.firebaseio.com" > .env

# 3. Build images
docker-compose build

# 4. Start services
docker-compose up -d

# 5. Verify services are running
docker-compose ps

# 6. View logs
docker-compose logs -f backend
docker-compose logs -f frontend
```

### Access Application

- **Frontend**: http://localhost:80
- **Backend API**: http://localhost:5000
- **Health Check**: http://localhost:5000/health

### Test the API

```powershell
# Get all faculties
curl http://localhost:5000/api/faculties

# Check backend health
curl http://localhost:5000/health
```

### Stop Services

```powershell
docker-compose down
```

---

## Step 3: Building Docker Images

### Build Individual Images

```powershell
# Build backend image
cd backend
docker build -t frrc-backend:latest .

# Build frontend image
cd ../frontend
docker build -t frrc-frontend:latest .

# Verify images
docker images | findstr frrc
```

### Push to Registry (Optional)

```powershell
# Tag for Docker Hub
docker tag frrc-backend:latest yourusername/frrc-backend:latest
docker tag frrc-frontend:latest yourusername/frrc-frontend:latest

# Login and push
docker login
docker push yourusername/frrc-backend:latest
docker push yourusername/frrc-frontend:latest
```

---

## Step 4: Deploy to Kubernetes (Local - Minikube)

### Setup Local Kubernetes

```powershell
# Option A: Use Docker Desktop Kubernetes (Recommended)
# Already enabled in Step 1

# Option B: Install Minikube for Windows
# Download: https://minikube.sigs.k8s.io/docs/start/

# Start Minikube
minikube start --cpus=4 --memory=4096

# Verify connection
kubectl cluster-info
```

### Deploy to Kubernetes

```powershell
# 1. Create namespace
kubectl apply -f k8s/namespace.yaml

# 2. Create ConfigMap and Secret
kubectl apply -f k8s/configmap.yaml

# Update Firebase secret (if using Config):
# First encode Firebase config:
# $content = Get-Content firebase-config.json -Raw
# $encoded = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($content))
# Write-Host $encoded

# 3. Load Docker images into Kubernetes (for local development)
# If using Docker Desktop:
# Just use the image as frrc-backend:latest

# 4. Deploy applications
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml

# 5. Check deployment status
kubectl get pods -n frrc
kubectl get deployments -n frrc
kubectl get services -n frrc

# 6. View pod logs
kubectl logs -n frrc deployment/frrc-backend
kubectl logs -n frrc deployment/frrc-frontend

# 7. Port forward to access locally
kubectl port-forward -n frrc svc/frontend 8080:80
kubectl port-forward -n frrc svc/backend 5001:5000
```

### Access Kubernetes Deployment

```powershell
# Frontend: http://localhost:8080
# Backend: http://localhost:5001

# Get service details
kubectl get svc -n frrc

# Describe deployment
kubectl describe deployment frrc-backend -n frrc
```

---

## Step 5: Deploy Auto-Scaling

```powershell
# Apply HPA (Horizontal Pod Autoscaler)
kubectl apply -f k8s/hpa.yaml

# Monitor autoscaling
kubectl get hpa -n frrc --watch

# Watch pods scale
kubectl get pods -n frrc --watch
```

---

## Step 6: Deploy with Ingress (Optional)

For production with custom domain:

```powershell
# 1. Install Nginx Ingress Controller (if not installed)
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml

# 2. Install Cert-Manager for HTTPS (optional)
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml

# 3. Update ingress.yaml with your domain
# Replace "frrc.yourdomain.com" with your actual domain

# 4. Apply ingress
kubectl apply -f k8s/ingress.yaml

# 5. Get ingress IP
kubectl get ingress -n frrc
```

---

## Step 7: Troubleshooting

### Check Pod Status

```powershell
# Describe pod for errors
kubectl describe pod <pod-name> -n frrc

# View pod logs
kubectl logs <pod-name> -n frrc

# SSH into pod
kubectl exec -it <pod-name> -n frrc -- /bin/bash
```

### Common Issues

| Issue | Solution |
|-------|----------|
| ImagePullBackOff | Use local image or push to registry |
| CrashLoopBackOff | Check logs: `kubectl logs <pod> -n frrc` |
| Backend connection failed | Verify Firebase credentials in Secret |
| Frontend shows "Cannot GET /" | Check Nginx config and frontend files |
| Database connection timeout | Verify FIREBASE_DB_URL and network connectivity |

### Reset Deployment

```powershell
# Delete all resources in namespace
kubectl delete namespace frrc

# Recreate
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml
# ... etc
```

---

## Step 8: Scaling and Monitoring

### Manual Scaling

```powershell
# Scale backend to 5 replicas
kubectl scale deployment frrc-backend -n frrc --replicas=5

# Check scaling
kubectl get deployments -n frrc
```

### Monitor Resources

```powershell
# View resource usage
kubectl top nodes
kubectl top pods -n frrc

# Get events
kubectl get events -n frrc --sort-by='.lastTimestamp'
```

---

## Step 9: Production Deployment (Cloud)

### Deploy to AWS EKS

```powershell
# 1. Install AWS CLI
# 2. Configure credentials: aws configure

# 3. Create EKS cluster
# Use AWS Console or eksctl

# 4. Update kubeconfig
aws eks update-kubeconfig --name your-cluster-name --region us-east-1

# 5. Push images to ECR
# Get ECR login token and push images

# 6. Update image names in deployment.yaml
# Change: frrc-backend:latest 
# To: <account>.dkr.ecr.us-east-1.amazonaws.com/frrc-backend:latest

# 7. Apply manifests
kubectl apply -f k8s/
```

### Deploy to Azure AKS

```powershell
# 1. Install Azure CLI
# 2. Login: az login

# 3. Create AKS cluster
az aks create --resource-group myResourceGroup --name myAKSCluster

# 4. Get credentials
az aks get-credentials --resource-group myResourceGroup --name myAKSCluster

# 5. Deploy
kubectl apply -f k8s/
```

---

## Step 10: Database Initialization

### Add Sample Faculty Data

```powershell
# Use Firebase Console or:
# Create a script to bulk import

# Or manually via API:
$token = "YOUR_FIREBASE_ID_TOKEN"
$faculties = @(
    @{name="Dr. John Smith"; subject="Mathematics"; year="1st"; tagline="Expert in Calculus"},
    @{name="Dr. Sarah Jones"; subject="Physics"; year="2nd"; tagline="Specializes in Mechanics"}
) | ConvertTo-Json

curl -X POST "http://localhost:5000/api/admin/faculties/bulk" `
  -H "Authorization: Bearer $token" `
  -H "Content-Type: application/json" `
  -d $faculties
```

---

## API Endpoints Reference

### Public Endpoints (No Auth)

```
GET  /api/faculties                    - List all faculties
GET  /api/faculties/<id>               - Get faculty details
GET  /api/faculties/<id>/comments      - Get faculty comments
```

### Student Endpoints (Auth Required)

```
POST /api/faculties/<id>/rate          - Rate a faculty (1-5)
POST /api/faculties/<id>/comments      - Add comment
```

### Admin Endpoints (Auth Required)

```
POST /api/admin/faculties              - Add single faculty
POST /api/admin/faculties/bulk         - Bulk import faculties
GET  /api/admin/faculties              - List all faculties
```

---

## Security Best Practices

1. **Environment Variables**: Store passwords and keys in secrets
2. **HTTPS**: Always use TLS in production
3. **Firebase Rules**: Configure Firebase security rules
4. **Rate Limiting**: Implement on backend for abuse prevention
5. **CORS**: Configure properly in Flask (currently allows all origins)

---

## Maintenance

### Update Images

```powershell
# Rebuild images
docker-compose build --no-cache

# Update Kubernetes
kubectl set image deployment/frrc-backend frrc-backend=frrc-backend:v2 -n frrc
```

### Backup Database

Firebase handles backups, but regularly export your data:

```powershell
# Export via Firebase Console: Project Settings → Backups
```

### Clean Up

```powershell
# Remove local images
docker rmi frrc-backend frrc-frontend

# Clean Docker system
docker system prune -a
```

---

## Support & Documentation

- [Flask Documentation](https://flask.palletsprojects.com/)
- [Firebase Documentation](https://firebase.google.com/docs)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Docker Documentation](https://docs.docker.com/)

---

**Created**: 2026-04-06  
**Version**: 1.0
