# Kubernetes Quick Reference

## Deploy to Kubernetes

```bash
# Deploy all resources from k8s/ directory
kubectl apply -f k8s/

# Deploy specific file
kubectl apply -f k8s/deployment.yaml

# Verify deployment
kubectl get all -n frrc
```

## View Status

```bash
# List resources
kubectl get pods -n frrc
kubectl get svc -n frrc
kubectl get deployments -n frrc
kubectl get pvc -n frrc

# Watch real-time
kubectl get pods -n frrc --watch
```

## Access Application

```bash
# Docker Desktop - Port forward
kubectl port-forward -n frrc svc/frontend 8080:80
# Then: http://localhost:8080

# Minikube - Get URL
minikube service frontend -n frrc

# NodePort (default 30080)
kubectl get svc frontend -n frrc -o jsonpath='{.spec.ports[0].nodePort}'
# Then: http://<worker-node-ip>:30080
```

## View Logs

```bash
# Backend logs
kubectl logs -n frrc deployment/frrc-backend

# Frontend logs
kubectl logs -n frrc deployment/frrc-frontend

# Follow logs (like tail -f)
kubectl logs -n frrc deployment/frrc-backend -f

# Previous pod (if crashed)
kubectl logs -n frrc deployment/frrc-backend --previous
```

## Debug

```bash
# Describe pod (find errors)
kubectl describe pod -n frrc <pod-name>

# Interactive shell in pod
kubectl exec -it -n frrc deployment/frrc-backend -- /bin/bash

# Single command in pod
kubectl exec -n frrc deployment/frrc-backend -- ls -la /app/data/

# Check events in namespace
kubectl get events -n frrc
```

## Database

```bash
# Backup database
kubectl cp frrc/<pod-name>:/app/data/faculties.db ./faculties.db

# Restore database
kubectl cp ./faculties.db frrc/<pod-name>:/app/data/faculties.db

# Query database from pod
kubectl exec -n frrc deployment/frrc-backend -- python3 << 'EOF'
import sqlite3
c = sqlite3.connect('/app/data/faculties.db').cursor()
c.execute('SELECT name, email FROM users')
for row in c.fetchall():
    print(row)
EOF
```

## Admin Credentials

**Default Login:**
- Email: `admin@faculty.local`
- Password: `admin123`

**Change in Production!** Edit `backend/app.py`:
```python
ADMIN_EMAIL = 'your-admin@domain.com'
ADMIN_PASSWORD = 'secure-password-here'
```

## Scaling

```bash
# Scale frontend to 3 replicas
kubectl scale deployment frrc-frontend --replicas=3 -n frrc

# View HPA status
kubectl get hpa -n frrc

# Describe HPA
kubectl describe hpa frrc-frontend-hpa -n frrc
```

## Restart Pods

```bash
# Restart backend
kubectl rollout restart deployment/frrc-backend -n frrc

# Restart frontend
kubectl rollout restart deployment/frrc-frontend -n frrc

# Watch restart
kubectl rollout status deployment/frrc-backend -n frrc
```

## Update Deployment

```bash
# Update image
kubectl set image deployment/frrc-backend backend=new-image:tag -n frrc

# Edit deployment
kubectl edit deployment frrc-backend -n frrc

# Apply updated YAML
kubectl apply -f k8s/deployment.yaml
```

## Storage

```bash
# List persistent volumes
kubectl get pv

# List persistent volume claims
kubectl get pvc -n frrc

# Describe PVC
kubectl describe pvc frrc-db-pvc -n frrc
```

## Delete/Cleanup

```bash
# Delete whole namespace
kubectl delete namespace frrc

# Delete specific resource
kubectl delete deployment frrc-backend -n frrc

# Delete all in namespace
kubectl delete all --all -n frrc
```

## Config

```bash
# Get current context
kubectl config current-context

# List contexts
kubectl config get-contexts

# Switch context
kubectl config use-context <context-name>

# Get cluster info
kubectl cluster-info

# Get node info
kubectl get nodes
kubectl describe node <node-name>
```

## Environment Variables

Backend environment variables (see `k8s/configmap.yaml`):
- `FLASK_ENV`: production
- `PORT`: 5000
- `DATABASE_PATH`: /app/data/faculties.db

Update ConfigMap:
```bash
kubectl edit configmap frrc-backend-config -n frrc
```

## Port Forwarding

```bash
# Forward backend API
kubectl port-forward -n frrc svc/backend 5000:5000

# Forward frontend web
kubectl port-forward -n frrc svc/frontend 8080:80

# Random local port
kubectl port-forward -n frrc svc/frontend :80

# Forward multiple
kubectl port-forward -n frrc svc/backend 5000:5000 svc/frontend 8080:80
```
