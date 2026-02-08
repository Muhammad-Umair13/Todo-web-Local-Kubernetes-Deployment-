# 🚀 Phase IV - Quick Command Reference

## Prerequisites Check

```bash
# Check Minikube
minikube status

# Check Helm
helm version

# Check images
minikube image ls | grep todo
```

## Deployment Commands

### Deploy with Helm (Recommended)

```bash
# From project root
cd helm

# Install
helm install todo-app ./todo-app -f ./todo-app/values-production.yaml

# Upgrade
helm upgrade todo-app ./todo-app -f ./todo-app/values-production.yaml

# Uninstall
helm uninstall todo-app
```

### Deploy with kubectl

```bash
# From project root
cd k8s

# Apply all
kubectl apply -f backend-config.yaml
kubectl apply -f backend-secrets.yaml
kubectl apply -f frontend-config.yaml
kubectl apply -f backend-deployment.yaml
kubectl apply -f frontend-deployment.yaml

# Delete all
kubectl delete -f .
```

## Access Application

```bash
# Get frontend URL (easiest)
minikube service todo-app-frontend --url

# Or manually
minikube ip  # Then open http://<ip>:30080

# For kubectl deployments
minikube service todo-frontend --url
```

## Status & Monitoring

```bash
# Quick status
kubectl get pods
kubectl get services
kubectl get deployments

# Detailed status
helm status todo-app                    # Helm release info
kubectl describe pod <pod-name>         # Pod details
kubectl top pods                        # Resource usage

# Logs
kubectl logs -l app=todo-backend --tail=50 -f      # Backend logs
kubectl logs -l app=todo-frontend --tail=50 -f     # Frontend logs
kubectl logs <pod-name> --previous                 # Previous logs
```

## Scaling

```bash
# Scale via Helm
helm upgrade todo-app ./todo-app --set backend.replicaCount=3
helm upgrade todo-app ./todo-app --set frontend.replicaCount=4

# Scale via kubectl
kubectl scale deployment todo-app-backend --replicas=3
kubectl scale deployment todo-app-frontend --replicas=4
```

## Updates & Rollbacks

```bash
# Update deployment
helm upgrade todo-app ./todo-app -f ./todo-app/values-production.yaml

# Rollback
helm rollback todo-app                  # Rollback to previous
helm rollback todo-app 2                # Rollback to revision 2

# Force restart pods
kubectl rollout restart deployment todo-app-backend
kubectl rollout restart deployment todo-app-frontend

# Check rollout status
kubectl rollout status deployment todo-app-backend
kubectl rollout status deployment todo-app-frontend
```

## Debugging

```bash
# Check pod events
kubectl describe pod <pod-name>

# Check service endpoints
kubectl get endpoints

# Check if backend is healthy
kubectl run test --image=curlimages/curl --rm -it --restart=Never -- \
  curl http://todo-app-backend:8000/health

# Exec into pod
kubectl exec -it <pod-name> -- sh

# Port forward for local testing
kubectl port-forward svc/todo-app-backend 8000:8000
kubectl port-forward svc/todo-app-frontend 3000:3000
```

## Helm Specific

```bash
# List releases
helm list

# Get release values
helm get values todo-app

# Get release manifest
helm get manifest todo-app

# Release history
helm history todo-app

# Dry run (test before applying)
helm install todo-app ./todo-app --dry-run --debug

# Template rendering (see final YAML)
helm template todo-app ./todo-app -f ./todo-app/values-production.yaml
```

## Configuration Updates

```bash
# Update backend secrets
helm upgrade todo-app ./todo-app \
  --set backend.secrets.databaseUrl="new-url" \
  --set backend.secrets.jwtSecret="new-secret" \
  --set backend.secrets.geminiApiKey="new-key"

# Update configuration
helm upgrade todo-app ./todo-app \
  --set backend.config.geminiModel="gemini-2.0-flash"

# Update image tags
helm upgrade todo-app ./todo-app \
  --set backend.image.tag="v1.1.0" \
  --set frontend.image.tag="v1.1.0"
```

## Cleanup

```bash
# Uninstall Helm release
helm uninstall todo-app

# Or delete kubectl resources
kubectl delete -f k8s/

# Verify cleanup
kubectl get all
```

## Minikube Management

```bash
# Start Minikube
minikube start

# Stop Minikube
minikube stop

# Delete Minikube cluster
minikube delete

# Load images
minikube image load todo_backend:latest
minikube image load todo-frontend:latest

# List loaded images
minikube image ls

# SSH into Minikube
minikube ssh

# Get Minikube IP
minikube ip

# Dashboard
minikube dashboard
```

## Useful Aliases

Add to your `.bashrc` or `.zshrc`:

```bash
# Kubectl shortcuts
alias k='kubectl'
alias kg='kubectl get'
alias kd='kubectl describe'
alias kl='kubectl logs'
alias kx='kubectl exec -it'

# Application specific
alias todo-pods='kubectl get pods -l app.kubernetes.io/instance=todo-app'
alias todo-logs-backend='kubectl logs -l app=todo-backend --tail=50 -f'
alias todo-logs-frontend='kubectl logs -l app=todo-frontend --tail=50 -f'
alias todo-status='helm status todo-app && kubectl get pods'
alias todo-restart='kubectl rollout restart deployment todo-app-backend todo-app-frontend'
```

## Common Workflows

### Initial Deployment
```bash
cd helm
helm install todo-app ./todo-app -f ./todo-app/values-production.yaml
minikube service todo-app-frontend --url
```

### Update After Code Changes
```bash
# Rebuild images
docker build -t todo_backend:latest ./backend
docker build -t todo-frontend:latest ./frontend

# Load to Minikube
minikube image load todo_backend:latest
minikube image load todo-frontend:latest

# Restart pods
kubectl rollout restart deployment todo-app-backend
kubectl rollout restart deployment todo-app-frontend
```

### Check Application Health
```bash
kubectl get pods
kubectl logs -l app=todo-backend --tail=20
kubectl logs -l app=todo-frontend --tail=20
minikube service todo-app-frontend --url
```

### Scale for Load Testing
```bash
helm upgrade todo-app ./todo-app \
  --set backend.replicaCount=5 \
  --set frontend.replicaCount=5
kubectl get pods -w
```

### Emergency Rollback
```bash
helm rollback todo-app
kubectl get pods -w
```

## Tips & Tricks

1. **Watch pods in real-time**: `kubectl get pods -w`
2. **Stream logs**: Use `-f` flag with `kubectl logs`
3. **Multiple resources**: `kubectl get pods,services,deployments`
4. **JSON output**: Add `-o json` or `-o yaml` to any `get` command
5. **Label selectors**: Use `-l app=todo-backend` to filter
6. **All namespaces**: Add `-A` or `--all-namespaces`
7. **Resource usage**: `kubectl top pods` (requires metrics-server)
8. **Events**: `kubectl get events --sort-by='.lastTimestamp'`

## Emergency Commands

```bash
# Pod won't start
kubectl describe pod <pod-name>
kubectl logs <pod-name> --previous

# Service not accessible
kubectl get endpoints
kubectl describe svc <service-name>

# Image pull error
minikube image ls | grep todo
minikube image load todo_backend:latest

# Out of resources
kubectl top nodes
kubectl top pods
kubectl describe nodes

# Force delete stuck pod
kubectl delete pod <pod-name> --grace-period=0 --force

# Reset everything
helm uninstall todo-app
kubectl delete all --all
minikube stop && minikube start
```

## Quick Troubleshooting

| Issue | Command |
|-------|---------|
| Pods not starting | `kubectl describe pod <pod-name>` |
| Can't access frontend | `minikube service todo-app-frontend --url` |
| Backend errors | `kubectl logs -l app=todo-backend --tail=100` |
| Service not found | `kubectl get svc` |
| Image not found | `minikube image ls \| grep todo` |
| High memory usage | `kubectl top pods` |
| Configuration issues | `kubectl get configmap <name> -o yaml` |
| Secret issues | `kubectl get secret <name> -o yaml` |

## Production Checklist

Before deploying to production:

```bash
# ✅ Test with dry-run
helm install todo-app ./todo-app --dry-run --debug

# ✅ Verify secrets
helm get values todo-app

# ✅ Check resource limits
kubectl describe pod <pod-name> | grep -A 5 Limits

# ✅ Test health endpoints
kubectl run test --image=curlimages/curl --rm -it --restart=Never -- \
  curl http://todo-app-backend:8000/health

# ✅ Verify scaling
kubectl scale deployment todo-app-backend --replicas=3
kubectl get pods -w

# ✅ Test rollback
helm rollback todo-app
```

---

**Quick Start**: `cd helm && helm install todo-app ./todo-app -f ./todo-app/values-production.yaml`

**Access App**: `minikube service todo-app-frontend --url`

**Check Status**: `kubectl get pods && helm status todo-app`
