.PHONY: build run test push deploy-gke clean

# Variables
GCP_PROJECT_ID ?= your-gcp-project-id
GCP_REGION ?= your-region
IMAGE_NAME = resume-extractor
IMAGE_TAG ?= latest
FULL_IMAGE = $(GCP_REGION)-docker.pkg.dev/$(GCP_PROJECT_ID)/artifacts/$(IMAGE_NAME):$(IMAGE_TAG)

# Build the Docker image
build:
	@echo "Building Docker image..."
	podman build -t $(IMAGE_NAME) .

# Run the application locally
run: build
	@echo "Starting container..."
	podman run -p 8080:8080 $(IMAGE_NAME)

# Run tests
test:
	@echo "Running tests..."
	cd app && python -m pytest -v --cov=.

# Push image to Artifact Registry
push: build
	@echo "Tagging and pushing to Artifact Registry..."
	podman tag $(IMAGE_NAME) $(FULL_IMAGE)
	podman push $(FULL_IMAGE)

# Deploy to GKE
deploy-gke:
	@echo "Deploying to GKE..."
	kubectl apply -f k8s/

# Clean up
clean:
	@echo "Cleaning up..."
	-podman rmi $(IMAGE_NAME) || true
	-podman rmi $(FULL_IMAGE) || true

# Help
help:
	@echo "Available targets:"
	@echo "  build       - Build the Docker image"
	@echo "  run         - Run the application locally"
	@echo "  test        - Run tests"
	@echo "  push        - Tag and push to Artifact Registry"
	@echo "  deploy-gke  - Deploy to GKE"
	@echo "  clean       - Remove local images"
