#!/bin/bash

# ==============================================================================
# Todo Application - Helm Deployment Script
# ==============================================================================
# This script automates the deployment of the Todo application to Kubernetes
# using Helm charts.
#
# Usage: ./deploy.sh [command] [options]
# Commands:
#   setup     - Create namespace and secrets
#   build     - Build Docker images (Minikube only)
#   deploy    - Deploy both backend and frontend
#   upgrade   - Upgrade existing deployments
#   status    - Show deployment status
#   logs      - Show application logs
#   clean     - Uninstall everything
# ==============================================================================

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="todo-app"
BACKEND_RELEASE="todo-backend"
FRONTEND_RELEASE="todo-frontend"
CHARTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$CHARTS_DIR")"

# Functions
print_header() {
    echo -e "${BLUE}===================================================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}===================================================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

check_prerequisites() {
    print_header "Checking Prerequisites"

    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl not found. Please install kubectl."
        exit 1
    fi
    print_success "kubectl found: $(kubectl version --client --short 2>/dev/null | head -n1)"

    # Check helm
    if ! command -v helm &> /dev/null; then
        print_error "helm not found. Please install Helm 3.x."
        exit 1
    fi
    print_success "helm found: $(helm version --short)"

    # Check cluster connection
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster. Please check your kubectl configuration."
        exit 1
    fi
    print_success "Connected to Kubernetes cluster"

    echo ""
}

setup_namespace() {
    print_header "Setting Up Namespace and Secrets"

    # Create namespace
    if kubectl get namespace $NAMESPACE &> /dev/null; then
        print_warning "Namespace '$NAMESPACE' already exists"
    else
        kubectl create namespace $NAMESPACE
        print_success "Created namespace '$NAMESPACE'"
    fi

    # Check if secrets exist
    if kubectl get secret todo-secrets -n $NAMESPACE &> /dev/null; then
        print_warning "Secret 'todo-secrets' already exists"
        read -p "Do you want to recreate it? (y/N): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            kubectl delete secret todo-secrets -n $NAMESPACE
            create_secrets
        fi
    else
        create_secrets
    fi

    echo ""
}

create_secrets() {
    print_info "Creating secrets..."

    # Check if secrets file exists
    if [ -f "$CHARTS_DIR/.secrets.env" ]; then
        print_info "Using secrets from .secrets.env file"
        kubectl create secret generic todo-secrets \
            --from-env-file="$CHARTS_DIR/.secrets.env" \
            --namespace=$NAMESPACE
        print_success "Created secrets from file"
    else
        print_warning "No .secrets.env file found. Creating with default values..."
        print_warning "⚠️  YOU MUST UPDATE THESE SECRETS BEFORE PRODUCTION USE!"

        # Generate a random JWT secret
        JWT_SECRET=$(openssl rand -base64 32)

        kubectl create secret generic todo-secrets \
            --from-literal=JWT_SECRET="$JWT_SECRET" \
            --from-literal=GEMINI_API_KEY='your-gemini-api-key-here-CHANGE-ME' \
            --namespace=$NAMESPACE

        print_success "Created secrets with default values"
        print_warning "Remember to update GEMINI_API_KEY!"
        print_info "To update: kubectl delete secret todo-secrets -n $NAMESPACE && kubectl create secret ..."
    fi
}

build_images() {
    print_header "Building Docker Images"

    # Check if running in Minikube
    if command -v minikube &> /dev/null && minikube status &> /dev/null; then
        print_info "Detected Minikube. Setting Docker environment..."
        eval $(minikube docker-env)
        print_success "Docker environment configured for Minikube"
    else
        print_warning "Not running in Minikube. Images will be built in local Docker."
    fi

    # Build backend
    print_info "Building backend image..."
    cd "$PROJECT_ROOT/backend"
    docker build -t todo-backend:latest .
    print_success "Backend image built"

    # Build frontend
    print_info "Building frontend image..."
    cd "$PROJECT_ROOT/frontend"
    docker build -t todo-frontend:latest .
    print_success "Frontend image built"

    # Verify images
    print_info "Verifying images..."
    docker images | grep -E "todo-(backend|frontend)" | head -2

    cd "$CHARTS_DIR"
    echo ""
}

deploy_app() {
    print_header "Deploying Application"

    # Deploy backend
    print_info "Deploying backend..."
    if helm list -n $NAMESPACE | grep -q $BACKEND_RELEASE; then
        print_warning "Backend release already exists. Use 'upgrade' command instead."
    else
        helm install $BACKEND_RELEASE "$CHARTS_DIR/todo-backend" \
            --namespace $NAMESPACE \
            --values "$CHARTS_DIR/todo-backend/values.yaml"
        print_success "Backend deployed"
    fi

    # Wait for backend to be ready
    print_info "Waiting for backend to be ready..."
    kubectl wait --for=condition=available --timeout=120s \
        deployment/$BACKEND_RELEASE -n $NAMESPACE || true

    # Deploy frontend
    print_info "Deploying frontend..."
    if helm list -n $NAMESPACE | grep -q $FRONTEND_RELEASE; then
        print_warning "Frontend release already exists. Use 'upgrade' command instead."
    else
        helm install $FRONTEND_RELEASE "$CHARTS_DIR/todo-frontend" \
            --namespace $NAMESPACE \
            --values "$CHARTS_DIR/todo-frontend/values.yaml"
        print_success "Frontend deployed"
    fi

    # Wait for frontend to be ready
    print_info "Waiting for frontend to be ready..."
    kubectl wait --for=condition=available --timeout=120s \
        deployment/$FRONTEND_RELEASE -n $NAMESPACE || true

    echo ""
    show_status
}

upgrade_app() {
    print_header "Upgrading Application"

    # Upgrade backend
    print_info "Upgrading backend..."
    helm upgrade $BACKEND_RELEASE "$CHARTS_DIR/todo-backend" \
        --namespace $NAMESPACE \
        --values "$CHARTS_DIR/todo-backend/values.yaml"
    print_success "Backend upgraded"

    # Upgrade frontend
    print_info "Upgrading frontend..."
    helm upgrade $FRONTEND_RELEASE "$CHARTS_DIR/todo-frontend" \
        --namespace $NAMESPACE \
        --values "$CHARTS_DIR/todo-frontend/values.yaml"
    print_success "Frontend upgraded"

    echo ""
    show_status
}

show_status() {
    print_header "Deployment Status"

    # Helm releases
    print_info "Helm Releases:"
    helm list -n $NAMESPACE

    echo ""
    print_info "Pods:"
    kubectl get pods -n $NAMESPACE

    echo ""
    print_info "Services:"
    kubectl get svc -n $NAMESPACE

    echo ""
    print_info "Ingress:"
    kubectl get ingress -n $NAMESPACE

    echo ""
    print_info "ConfigMaps:"
    kubectl get configmap -n $NAMESPACE

    echo ""
    print_info "Secrets:"
    kubectl get secret -n $NAMESPACE

    # Get Minikube IP if available
    if command -v minikube &> /dev/null && minikube status &> /dev/null; then
        echo ""
        print_success "Access the application at: http://todo.local"
        print_info "Make sure to add '$(minikube ip) todo.local' to your /etc/hosts file"
    fi

    echo ""
}

show_logs() {
    print_header "Application Logs"

    echo "Select which logs to view:"
    echo "1) Backend"
    echo "2) Frontend"
    echo "3) Both (tail -f)"
    read -p "Enter choice [1-3]: " choice

    case $choice in
        1)
            kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=todo-backend --tail=100 -f
            ;;
        2)
            kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=todo-frontend --tail=100 -f
            ;;
        3)
            echo "Opening logs in split view..."
            print_info "Backend logs:"
            kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=todo-backend --tail=50
            echo ""
            print_info "Frontend logs:"
            kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=todo-frontend --tail=50
            ;;
        *)
            print_error "Invalid choice"
            ;;
    esac
}

clean_all() {
    print_header "Cleaning Up"

    read -p "This will delete all todo-app resources. Are you sure? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Cancelled"
        exit 0
    fi

    # Uninstall Helm releases
    print_info "Uninstalling Helm releases..."
    helm uninstall $FRONTEND_RELEASE -n $NAMESPACE 2>/dev/null || print_warning "Frontend release not found"
    helm uninstall $BACKEND_RELEASE -n $NAMESPACE 2>/dev/null || print_warning "Backend release not found"

    # Delete secrets
    print_info "Deleting secrets..."
    kubectl delete secret todo-secrets -n $NAMESPACE 2>/dev/null || print_warning "Secret not found"

    # Delete namespace (optional)
    read -p "Delete namespace '$NAMESPACE'? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        kubectl delete namespace $NAMESPACE
        print_success "Namespace deleted"
    else
        print_info "Namespace preserved"
    fi

    print_success "Cleanup complete"
    echo ""
}

# Main script
main() {
    case "${1:-}" in
        setup)
            check_prerequisites
            setup_namespace
            ;;
        build)
            check_prerequisites
            build_images
            ;;
        deploy)
            check_prerequisites
            setup_namespace
            deploy_app
            ;;
        upgrade)
            check_prerequisites
            upgrade_app
            ;;
        status)
            check_prerequisites
            show_status
            ;;
        logs)
            check_prerequisites
            show_logs
            ;;
        clean)
            check_prerequisites
            clean_all
            ;;
        *)
            echo "Usage: $0 {setup|build|deploy|upgrade|status|logs|clean}"
            echo ""
            echo "Commands:"
            echo "  setup     - Create namespace and secrets"
            echo "  build     - Build Docker images (Minikube only)"
            echo "  deploy    - Deploy both backend and frontend"
            echo "  upgrade   - Upgrade existing deployments"
            echo "  status    - Show deployment status"
            echo "  logs      - Show application logs"
            echo "  clean     - Uninstall everything"
            echo ""
            echo "Example full deployment:"
            echo "  $0 setup    # Create namespace and secrets"
            echo "  $0 build    # Build Docker images"
            echo "  $0 deploy   # Deploy to Kubernetes"
            echo "  $0 status   # Check deployment status"
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
