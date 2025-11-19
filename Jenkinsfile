pipeline {
    agent any
    
    environment {
        GCP_PROJECT_ID = 'your-gcp-project-id'
        GCP_REGION = 'your-region'  // e.g., 'us-central1'
        GKE_CLUSTER = 'your-gke-cluster-name'
        GKE_ZONE = 'your-zone'  // e.g., 'us-central1-a'
        IMAGE_TAG = "gcr.io/${GCP_PROJECT_ID}/resume-extractor:${env.BUILD_NUMBER}"
        GCP_CREDENTIALS = credentials('gcp-service-account')
    }
    
    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        
        stage('Set up GCP') {
            steps {
                // Write service account key to file
                sh 'echo "${GCP_CREDENTIALS}" > gcp-key.json'
                
                // Authenticate with GCP
                withCredentials([file(credentialsId: 'gcp-service-account', variable: 'GCP_KEY')]) {
                    sh 'gcloud auth activate-service-account --key-file=${GCP_KEY}'
                    sh 'gcloud config set project ${GCP_PROJECT_ID}'
                    sh 'gcloud auth configure-docker ${GCP_REGION}-docker.pkg.dev --quiet'
                }
            }
        }
        
        stage('Build with Podman') {
            steps {
                script {
                    // Build the container image
                    sh "podman build -t ${IMAGE_TAG} ."
                    
                    // Tag for Artifact Registry
                    sh "podman tag ${IMAGE_TAG} ${GCP_REGION}-docker.pkg.dev/${GCP_PROJECT_ID}/artifacts/resume-extractor:${env.BUILD_NUMBER}"
                }
            }
        }
        
        stage('Push to Artifact Registry') {
            steps {
                // Push to Google Artifact Registry
                sh "podman push ${GCP_REGION}-docker.pkg.dev/${GCP_PROJECT_ID}/artifacts/resume-extractor:${env.BUILD_NUMBER}"
            }
        }
        
        stage('Deploy to GKE') {
            steps {
                script {
                    // Configure kubectl
                    withCredentials([file(credentialsId: 'gcp-service-account', variable: 'GCP_KEY')]) {
                        sh "gcloud container clusters get-credentials ${GKE_CLUSTER} --zone ${GKE_ZONE} --project ${GCP_PROJECT_ID}"
                    }
                    
                    // Update deployment with new image
                    sh "kubectl set image deployment/resume-extractor resume-extractor=${GCP_REGION}-docker.pkg.dev/${GCP_PROJECT_ID}/artifacts/resume-extractor:${env.BUILD_NUMBER} --record"
                    
                    // Wait for rollout to complete
                    sh 'kubectl rollout status deployment/resume-extractor'
                    
                    // Update the latest tag
                    sh "kubectl set image deployment/resume-extractor resume-extractor=${GCP_REGION}-docker.pkg.dev/${GCP_PROJECT_ID}/artifacts/resume-extractor:latest --record"
                }
            }
        }
    }
    
    post {
        always {
            // Clean up
            sh 'rm -f gcp-key.json'
            
            // Clean up podman images
            sh 'podman rmi ${IMAGE_TAG} || true'
            sh "podman rmi ${GCP_REGION}-docker.pkg.dev/${GCP_PROJECT_ID}/artifacts/resume-extractor:${env.BUILD_NUMBER} || true"
            
            // Clean workspace
            cleanWs()
        }
    }
}
