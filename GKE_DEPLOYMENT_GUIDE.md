# GKE Deployment Guide with External IP

This guide walks through deploying the resume-skills-extractor to Google Kubernetes Engine (GKE) with a public external IP.

## Prerequisites

- Google Cloud SDK (`gcloud` CLI)
- Docker installed locally
- `kubectl` (typically installed with gcloud)
- Active GCP project with billing enabled
- Sufficient quota for GKE cluster (CPU, memory, IPs)

## Step 1: Set Your GCP Variables

Replace these with your actual values:

```bash
export PROJECT_ID="your-gcp-project-id"
export REGION="us-central1"
export CLUSTER_NAME="resume-extractor-cluster"
export IMAGE_NAME="resume-extractor"
export REGISTRY="gcr.io"
```

Example:
```bash
export PROJECT_ID="my-awesome-project"
export REGION="us-central1"
export CLUSTER_NAME="resume-extractor-cluster"
export IMAGE_NAME="resume-extractor"
export REGISTRY="gcr.io"
```

## Step 2: Authenticate with GCP

```bash
gcloud auth login
gcloud config set project $PROJECT_ID
```

## Step 3: Configure Docker for GCP Container Registry

```bash
gcloud auth configure-docker
```

## Step 4: Build and Push Docker Image to GCP

From the repository root:

```bash
docker build -t ${REGISTRY}/${PROJECT_ID}/${IMAGE_NAME}:latest .
docker push ${REGISTRY}/${PROJECT_ID}/${IMAGE_NAME}:latest
```

## Step 5: Create a GKE Cluster (if not already created)

```bash
gcloud container clusters create $CLUSTER_NAME \
  --region $REGION \
  --num-nodes 2 \
  --machine-type n1-standard-2 \
  --enable-autorepair \
  --enable-autoupgrade \
  --enable-ip-alias
```

## Step 6: Get Cluster Credentials

```bash
gcloud container clusters get-credentials $CLUSTER_NAME --region $REGION
```

## Step 7: Reserve a Static External IP Address

```bash
gcloud compute addresses create resume-extractor-ip --region $REGION
```

Get the reserved IP:
```bash
EXTERNAL_IP=$(gcloud compute addresses describe resume-extractor-ip --region $REGION --format='value(address)')
echo $EXTERNAL_IP
```

## Step 8: Update the Deployment and Service Manifests

Update `k8s/deployment.yaml` with your image:

```yaml
# In the containers section, replace the image line:
image: gcr.io/PROJECT_ID/resume-extractor:latest
# with
image: gcr.io/my-awesome-project/resume-extractor:latest
```

Or use `kubectl` to patch it directly after deployment.

## Step 9: Deploy to GKE

```bash
# Create a namespace (optional)
kubectl create namespace resume-extractor

# Deploy the application
kubectl apply -f k8s/deployment.yaml -n resume-extractor
kubectl apply -f k8s/service.yaml -n resume-extractor
```

## Step 10: Assign the Static IP to the Service

Get the LoadBalancer service name:
```bash
kubectl get svc -n resume-extractor
```

Patch the service to use your reserved static IP (this varies by GCP setup, typically done via annotations):

```bash
kubectl patch svc resume-extractor-service -n resume-extractor -p \
  '{"spec":{"loadBalancerIP":"'$EXTERNAL_IP'"}}'
```

## Step 11: Verify the Deployment

Check pod status:
```bash
kubectl get pods -n resume-extractor
kubectl describe pods -n resume-extractor
```

Check service status and external IP:
```bash
kubectl get svc -n resume-extractor
```

Wait 1-2 minutes for the external IP to be assigned. You should see output like:

```
NAME                       TYPE           CLUSTER-IP     EXTERNAL-IP       PORT(S)        AGE
resume-extractor-service   LoadBalancer   10.x.x.x       YOUR.EXTERNAL.IP   80:xxxxx/TCP   2m
```

## Step 12: Test the API

Once you have the external IP, test the API:

```bash
# Health check
curl http://$EXTERNAL_IP/health

# Extract skills
curl -X POST http://$EXTERNAL_IP/extract \
  -H "Content-Type: application/json" \
  -d '{"text":"I have experience with Python, Kubernetes, and AWS"}'
```

## Step 13: View Logs

Check application logs:
```bash
kubectl logs -n resume-extractor -l app=resume-extractor -f
```

## Cleanup

To delete the deployment and release resources:

```bash
# Delete deployment and service
kubectl delete -f k8s/deployment.yaml -n resume-extractor
kubectl delete -f k8s/service.yaml -n resume-extractor

# Delete the static IP
gcloud compute addresses delete resume-extractor-ip --region $REGION

# Delete the GKE cluster (if no longer needed)
gcloud container clusters delete $CLUSTER_NAME --region $REGION
```

## Troubleshooting

### Pod is stuck in `Pending`
- Check cluster resources: `kubectl describe nodes`
- Check pod events: `kubectl describe pod <pod-name> -n resume-extractor`

### Service doesn't get an external IP
- Ensure the cluster has load balancer quota
- Check firewall rules: `gcloud compute firewall-rules list`

### Image pull errors
- Verify the image exists: `gcloud container images list`
- Check credentials: `gcloud auth configure-docker`

### Connection refused
- Verify the service is running: `kubectl get svc -n resume-extractor`
- Check pod logs: `kubectl logs -n resume-extractor <pod-name>`

---

**Created:** November 2025  
**For issues or questions:** Check GCP documentation on GKE and LoadBalancer services.
