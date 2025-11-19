# Resume Skills Extractor

A Flask-based web service that extracts skills from resume text using pattern matching and fuzzy matching.

## Features

- Extract skills from resume text via REST API
- Support for JSON POST requests and file uploads (.txt)
- Fast, lightweight, and containerized with Docker
- Kubernetes-ready with LoadBalancer service for public access
- Easy deployment to Google Kubernetes Engine (GKE) with external IP

## Project Structure

```
resume-skills-extractor/
├── app/
│   ├── app.py                 # Flask application
│   ├── extractor.py           # SkillExtractor class
│   ├── skills.json            # Skills database
│   └── requirements.txt        # App dependencies
├── k8s/
│   ├── deployment.yaml        # Kubernetes deployment
│   └── service.yaml           # Kubernetes LoadBalancer service
├── Dockerfile                 # Docker image definition
├── GKE_DEPLOYMENT_GUIDE.md   # Detailed GKE deployment guide
├── deploy-to-gke.sh          # Automated deployment script (Linux/macOS)
├── deploy-to-gke.ps1         # Automated deployment script (Windows)
└── README.md                 # This file
```

## Quick Start - Local Development

### Prerequisites

- Python 3.x
- pip

### Run Locally

1. Install dependencies:
   ```bash
   cd app
   pip install Flask==2.3.3 Werkzeug==2.3.7 gunicorn==21.2.0 python-dotenv==1.0.0 rapidfuzz==3.4.0
   ```

2. Start the Flask app:
   ```bash
   python app.py
   ```

3. The app will run on `http://localhost:8080`

### API Endpoints

#### Health Check
```bash
curl http://localhost:8080/health
# Response: {"status":"ok"}
```

#### Extract Skills (JSON)
```bash
curl -X POST http://localhost:8080/extract \
  -H "Content-Type: application/json" \
  -d '{"text":"I have 5 years of experience with Python, Kubernetes, AWS, and Docker"}'
```

#### Extract Skills (File Upload)
```bash
curl -X POST http://localhost:8080/extract \
  -F "file=@resume.txt"
```

Response Example:
```json
{
  "skills": [
    {"skill": "Python", "match": "python", "confidence": 1.0},
    {"skill": "Kubernetes", "match": "kubernetes", "confidence": 1.0},
    {"skill": "AWS", "match": "aws", "confidence": 1.0},
    {"skill": "Docker", "match": "docker", "confidence": 1.0}
  ],
  "duration_ms": 12,
  "total_found": 4
}
```

## Docker Deployment

### Build Docker Image

```bash
docker build -t resume-extractor:latest .
```

### Run Container Locally

```bash
docker run -p 8080:8080 resume-extractor:latest
```

Test:
```bash
curl http://localhost:8080/health
```

## GKE Deployment (Google Kubernetes Engine)

### Prerequisites

- Google Cloud account with a project
- `gcloud` CLI configured
- `kubectl` installed
- Docker installed

### Quick Deploy (Automated)

**For Windows (PowerShell):**
```powershell
$env:PROJECT_ID = "your-gcp-project-id"
$env:REGION = "us-central1"
.\deploy-to-gke.ps1 -ProjectId $env:PROJECT_ID -Region $env:REGION
```

**For Linux/macOS:**
```bash
export PROJECT_ID="your-gcp-project-id"
export REGION="us-central1"
chmod +x deploy-to-gke.sh
./deploy-to-gke.sh
```

The script will:
1. Build and push Docker image to Google Container Registry
2. Create a GKE cluster (if needed)
3. Reserve a static external IP
4. Deploy the app to Kubernetes
5. Assign the external IP to the LoadBalancer service

### Manual Deployment Steps

Refer to [GKE_DEPLOYMENT_GUIDE.md](./GKE_DEPLOYMENT_GUIDE.md) for detailed manual deployment instructions including:
- Step-by-step setup
- Static IP reservation
- Service verification
- Testing the deployed API
- Troubleshooting tips

### Verify Deployment

```bash
# Check service and external IP
kubectl get svc -n resume-extractor

# Check pod status
kubectl get pods -n resume-extractor

# View logs
kubectl logs -n resume-extractor -l app=resume-extractor -f
```

### Test the Deployed Service

Once you have the external IP (e.g., `35.123.45.67`):

```bash
# Health check
curl http://35.123.45.67/health

# Extract skills
curl -X POST http://35.123.45.67/extract \
  -H "Content-Type: application/json" \
  -d '{"text":"Expert in Python, AWS, Kubernetes, and cloud architecture"}'
```

### Cleanup GCP Resources

```bash
# Delete the deployment
kubectl delete -f k8s/deployment.yaml -n resume-extractor
kubectl delete -f k8s/service.yaml -n resume-extractor

# Release the static IP
gcloud compute addresses delete resume-extractor-ip --region us-central1

# Delete the GKE cluster
gcloud container clusters delete resume-extractor-cluster --region us-central1
```

## API Reference

### POST /extract

Extracts skills from provided text.

**Request:**
```json
{
  "text": "I have experience with Python, Kubernetes, Docker, and AWS"
}
```

**Response:**
```json
{
  "skills": [
    {"skill": "Python", "match": "python", "confidence": 1.0},
    {"skill": "Kubernetes", "match": "kubernetes", "confidence": 1.0},
    {"skill": "Docker", "match": "docker", "confidence": 1.0},
    {"skill": "AWS", "match": "aws", "confidence": 1.0}
  ],
  "duration_ms": 15,
  "total_found": 4
}
```

### GET /health

Health check endpoint.

**Response:**
```json
{"status": "ok"}
```

## Configuration

Skills are loaded from `app/skills.json`. You can customize the skills list by editing this file:

```json
{
  "Python": ["python", "py"],
  "Kubernetes": ["kubernetes", "k8s"],
  "Docker": ["docker"],
  "AWS": ["aws", "amazon web services"]
}
```

## Architecture

### Local (Flask Development Server)
```
Client → Flask App (localhost:8080) → Skills Database
```

### GKE Deployment
```
Internet → Load Balancer (External IP) → Pod (App Container) → Skills Database
                                      └→ Pod (App Container)
```

## Environment Variables

- `FLASK_ENV`: Set to `production` for production deployments (default: development)
- `FLASK_DEBUG`: Set to `0` for production (default: 0 in production)

## Troubleshooting

### Local App Issues
- Ensure port 8080 is available: `netstat -an | grep 8080`
- Check Python version: `python --version` (3.x required)
- Reinstall dependencies: `pip install --force-reinstall -r app/requirements.txt`

### GKE Deployment Issues
See [GKE_DEPLOYMENT_GUIDE.md](./GKE_DEPLOYMENT_GUIDE.md#troubleshooting)

## License

MIT License

## Contact

For issues or questions about the deployment, refer to the documentation files in the repository.
   
   # GCP Configuration
   GCP_PROJECT_ID=your-gcp-project-id
   GCP_REGION=your-gcp-region
   ```

## Development

### Running the application

```bash
make run
```

The API will be available at `http://localhost:8080`

### Running tests

```bash
make test
```

### Code formatting

```bash
black .
isort .
```

## API Documentation

Once the application is running, access the interactive API documentation at:
- Swagger UI: `http://localhost:8080/docs`
- ReDoc: `http://localhost:8080/redoc`

## Deployment

### Building the Docker image

```bash
make build
```

### Pushing to Artifact Registry

```bash
make push
```

### Deploying to GKE

```bash
make deploy-gke
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
