# GKE Deployment Script for Windows PowerShell
# Automates the complete deployment process to Google Kubernetes Engine

param(
    [string]$ProjectId = "my-project",
    [string]$Region = "us-central1",
    [string]$ClusterName = "resume-extractor-cluster",
    [string]$Namespace = "resume-extractor"
)

$ErrorActionPreference = "Stop"
$ImageName = "resume-extractor"
$Registry = "gcr.io"

function Write-Success { Write-Host "✓ $args" -ForegroundColor Green }
function Write-Step { Write-Host "`n[STEP] $args" -ForegroundColor Cyan }
function Write-Error { Write-Host "[ERROR] $args" -ForegroundColor Red }

Write-Host "=== Resume Skills Extractor - GKE Deployment ===" -ForegroundColor Cyan

# Check prerequisites
Write-Step "Checking prerequisites"
$tools = @("gcloud", "kubectl", "docker")
foreach ($tool in $tools) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        Write-Error "$tool not found. Please install it."
        exit 1
    }
}
Write-Success "gcloud, kubectl, and docker are installed"

# Set GCP project
Write-Step "Setting up GCP project"
gcloud config set project $ProjectId
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to set GCP project"
    exit 1
}
Write-Success "GCP project set to $ProjectId"

# Configure Docker
Write-Step "Configuring Docker for GCP Container Registry"
gcloud auth configure-docker --quiet
Write-Success "Docker configured"

# Build and push image
Write-Step "Building Docker image"
$FullImageName = "${Registry}/${ProjectId}/${ImageName}:latest"
docker build -t $FullImageName .
if ($LASTEXITCODE -ne 0) {
    Write-Error "Docker build failed"
    exit 1
}
Write-Success "Image built: $FullImageName"

Write-Step "Pushing image to GCP Container Registry"
docker push $FullImageName
if ($LASTEXITCODE -ne 0) {
    Write-Error "Docker push failed"
    exit 1
}
Write-Success "Image pushed"

# Check/create GKE cluster
Write-Step "Checking GKE cluster"
$clusterExists = & {
    gcloud container clusters describe $ClusterName --region $Region 2>$null
    $LASTEXITCODE -eq 0
}

if ($clusterExists) {
    Write-Success "Cluster '$ClusterName' already exists"
} else {
    Write-Step "Creating new cluster '$ClusterName'..."
    gcloud container clusters create $ClusterName `
        --region $Region `
        --num-nodes 2 `
        --machine-type n1-standard-2 `
        --enable-autorepair `
        --enable-autoupgrade `
        --enable-ip-alias `
        --quiet
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Cluster creation failed"
        exit 1
    }
    Write-Success "Cluster created"
}

# Get credentials
Write-Step "Getting cluster credentials"
gcloud container clusters get-credentials $ClusterName --region $Region --quiet
Write-Success "Credentials configured"

# Create namespace
Write-Step "Setting up Kubernetes namespace"
kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f -
Write-Success "Namespace '$Namespace' ready"

# Reserve static IP
Write-Step "Reserving static external IP"
$ipExists = & {
    gcloud compute addresses describe resume-extractor-ip --region $Region 2>$null
    $LASTEXITCODE -eq 0
}

if ($ipExists) {
    Write-Success "Static IP already reserved"
} else {
    gcloud compute addresses create resume-extractor-ip --region $Region --quiet
    Write-Success "Static IP created"
}

$ExternalIp = gcloud compute addresses describe resume-extractor-ip --region $Region --format='value(address)'
Write-Success "External IP: $ExternalIp"

# Update deployment manifest
Write-Step "Updating deployment manifest"
$deploymentFile = "k8s\deployment.yaml"
(Get-Content $deploymentFile) -replace 'image: gcr.io/PROJECT_ID/resume-extractor:latest', "image: $FullImageName" | Set-Content $deploymentFile
Write-Success "Deployment manifest updated"

# Deploy
Write-Step "Deploying to GKE"
kubectl apply -f k8s\deployment.yaml -n $Namespace
kubectl apply -f k8s\service.yaml -n $Namespace
Write-Success "Deployment applied"

# Patch service with static IP
Write-Step "Assigning static IP to service"
$patch = @{
    spec = @{
        loadBalancerIP = $ExternalIp
    }
} | ConvertTo-Json
kubectl patch svc resume-extractor-service -n $Namespace -p $patch

# Wait for external IP
Write-Step "Waiting for LoadBalancer to be ready (this may take 1-2 minutes)..."
$maxAttempts = 30
for ($i = 1; $i -le $maxAttempts; $i++) {
    $assignedIp = kubectl get svc resume-extractor-service -n $Namespace -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>$null
    if ($assignedIp) {
        Write-Success "External IP assigned: $assignedIp"
        break
    }
    Write-Host "Waiting... ($i/$maxAttempts)" -ForegroundColor Yellow
    Start-Sleep -Seconds 5
}

# Display service details
Write-Step "Service details"
kubectl get svc resume-extractor-service -n $Namespace

# Display pod status
Write-Step "Pod status"
kubectl get pods -n $Namespace

Write-Host "`n=== Deployment Complete ===" -ForegroundColor Green
Write-Host "Service URL: http://$ExternalIp" -ForegroundColor Cyan
Write-Host "`nQuick test commands:" -ForegroundColor Yellow
Write-Host "curl http://$ExternalIp/health"
Write-Host "curl -X POST http://$ExternalIp/extract -H 'Content-Type: application/json' -d '{\"text\":\"I have experience with Python, Kubernetes, and AWS\"}'"
Write-Host "`nView logs:" -ForegroundColor Yellow
Write-Host "kubectl logs -n $Namespace -l app=resume-extractor -f"
