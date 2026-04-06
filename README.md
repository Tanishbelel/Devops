# FRRC Faculty Review App - Quick Start

## 🚀 Quick Start (5 minutes)

### Prerequisites
- Docker Desktop installed with Kubernetes enabled
- Firebase account with project created
- Git & terminal access

### Step 1: Setup Firebase
```bash
# 1. Go to Firebase Console
# 2. Create project → Enable Auth (Email/Password) → Enable Realtime Database
# 3. Download service account JSON → save as backend/firebase-config.json
# 4. Copy web config → update frontend/firebase-config.js
```

### Step 2: Local Development
```bash
# Navigate to project
cd frrc-faculty-review-app

# Build and run with Docker Compose
docker-compose up -d

# Access at:
# Frontend: http://localhost
# Backend: http://localhost:5000/health
```

### Step 3: Deploy to Kubernetes
```bash
# Apply all manifests
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml

# Port forward to access
kubectl port-forward -n frrc svc/frontend 8080:80

# Access at: http://localhost:8080
```

## 📊 Project Features

- ✅ Anonymous rating system (1-5 stars)
- ✅ Faculty comments and reviews
- ✅ Admin bulk import
- ✅ Firebase authentication
- ✅ Minimal, clean UI
- ✅ Docker & Kubernetes ready
- ✅ Auto-scaling configured

## 🐛 Troubleshooting

| Problem | Solution |
|---------|----------|
| Cannot access frontend | Run: `kubectl port-forward -n frrc svc/frontend 8080:80` |
| Backend not responding | Check: `kubectl logs -n frrc deployment/frrc-backend` |
| Firebase connection error | Verify credentials in `configmap.yaml` |

## 📚 Full Documentation
See [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md) for complete setup instructions.

---

**Ready to deploy?** Follow the step-by-step [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)
