#!/bin/bash
# GKE Deployment Script - Automates the complete deployment process

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration (modify as needed)
PROJECT_ID="${PROJECT_ID:-my-project}"
REGION="${REGION:-us-central1}"
CLUSTER_NAME="${CLUSTER_NAME:-resume-extractor-cluster}"
IMAGE_NAME="resume-extractor"
REGISTRY="gcr.io"
NAMESPACE="resume-extractor"

echo -e "${YELLOW}=== Resume Skills Extractor - GKE Deployment ===${NC}"

# Function to print step headers
print_step() {
    echo -e "\n${GREEN}[STEP] $1${NC}"
}

# Function to handle errors
error_exit() {
    echo -e "${RED}[ERROR] $1${NC}"
    exit 1
}

# Validate required tools
print_step "Checking prerequisites"
command -v gcloud &> /dev/null || error_exit "gcloud CLI not found. Please install it."
command -v kubectl &> /dev/null || error_exit "kubectl not found. Please install it."
command -v docker &> /dev/null || error_exit "docker not found. Please install it."

echo "✓ gcloud, kubectl, and docker are installed"

# Verify GCP project
print_step "Setting up GCP project"
gcloud config set project $PROJECT_ID || error_exit "Failed to set GCP project"
echo "✓ GCP project set to $PROJECT_ID"

# Configure Docker
print_step "Configuring Docker for GCP Container Registry"
gcloud auth configure-docker --quiet
echo "✓ Docker configured"

# Build and push image
print_step "Building Docker image"
docker build -t ${REGISTRY}/${PROJECT_ID}/${IMAGE_NAME}:latest . || error_exit "Docker build failed"
echo "✓ Image built: ${REGISTRY}/${PROJECT_ID}/${IMAGE_NAME}:latest"

print_step "Pushing image to GCP Container Registry"
docker push ${REGISTRY}/${PROJECT_ID}/${IMAGE_NAME}:latest || error_exit "Docker push failed"
echo "✓ Image pushed"

# Create GKE cluster if needed
print_step "Checking GKE cluster"
if gcloud container clusters describe $CLUSTER_NAME --region $REGION &> /dev/null; then
    echo "✓ Cluster '$CLUSTER_NAME' already exists"
else
    echo "Creating new cluster '$CLUSTER_NAME'..."
    gcloud container clusters create $CLUSTER_NAME \
        --region $REGION \
        --num-nodes 2 \
        --machine-type n1-standard-2 \
        --enable-autorepair \
        --enable-autoupgrade \
        --enable-ip-alias \
        --quiet || error_exit "Cluster creation failed"
    echo "✓ Cluster created"
fi

# Get cluster credentials
print_step "Getting cluster credentials"
gcloud container clusters get-credentials $CLUSTER_NAME --region $REGION --quiet
echo "✓ Credentials configured"

# Create namespace
print_step "Setting up Kubernetes namespace"
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
echo "✓ Namespace '$NAMESPACE' ready"

# Create/reserve static IP
print_step "Reserving static external IP"
if gcloud compute addresses describe resume-extractor-ip --region $REGION &> /dev/null; then
    echo "✓ Static IP already reserved"
else
    gcloud compute addresses create resume-extractor-ip --region $REGION --quiet
    echo "✓ Static IP created"
fi

EXTERNAL_IP=$(gcloud compute addresses describe resume-extractor-ip --region $REGION --format='value(address)')
echo "✓ External IP: $EXTERNAL_IP"

# Update deployment manifest with correct image
print_step "Updating deployment manifest"
sed -i.bak "s|image: gcr.io/PROJECT_ID/resume-extractor:latest|image: ${REGISTRY}/${PROJECT_ID}/${IMAGE_NAME}:latest|g" k8s/deployment.yaml
echo "✓ Deployment manifest updated"

# Deploy
print_step "Deploying to GKE"
kubectl apply -f k8s/deployment.yaml -n $NAMESPACE
kubectl apply -f k8s/service.yaml -n $NAMESPACE
echo "✓ Deployment applied"

# Patch service with static IP
print_step "Assigning static IP to service"
kubectl patch svc resume-extractor-service -n $NAMESPACE -p "{\"spec\":{\"loadBalancerIP\":\"$EXTERNAL_IP\"}}" || echo "Note: Static IP assignment may not be immediately available"

# Wait for external IP
print_step "Waiting for LoadBalancer to be ready (this may take 1-2 minutes)"
for i in {1..30}; do
    ASSIGNED_IP=$(kubectl get svc resume-extractor-service -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
    if [ ! -z "$ASSIGNED_IP" ]; then
        echo "✓ External IP assigned: $ASSIGNED_IP"
        break
    fi
    echo "Waiting... ($i/30)"
    sleep 5
done

# Display service details
print_step "Service details"
kubectl get svc resume-extractor-service -n $NAMESPACE

# Display pod status
print_step "Pod status"
kubectl get pods -n $NAMESPACE

echo -e "\n${GREEN}=== Deployment Complete ===${NC}"
echo -e "Service URL: http://${EXTERNAL_IP}"
echo -e "\n${YELLOW}Quick test commands:${NC}"
echo "curl http://${EXTERNAL_IP}/health"
echo "curl -X POST http://${EXTERNAL_IP}/extract -H 'Content-Type: application/json' -d '{\"text\":\"I have experience with Python, Kubernetes, and AWS\"}'"
echo -e "\n${YELLOW}View logs:${NC}"
echo "kubectl logs -n $NAMESPACE -l app=resume-extractor -f"
