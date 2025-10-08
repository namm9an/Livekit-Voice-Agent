#!/bin/bash

# LiveKit Voice Agent Deployment Script
# This script handles deployment to various platforms

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -p, --platform PLATFORM    Deployment platform (docker, vercel, railway, heroku)"
    echo "  -e, --environment ENV       Environment (development, staging, production)"
    echo "  -t, --tag TAG              Docker image tag (default: latest)"
    echo "  -h, --help                 Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 --platform docker --environment production"
    echo "  $0 -p vercel -e staging"
    echo "  $0 -p railway --tag v1.0.0"
}

# Default values
PLATFORM=""
ENVIRONMENT="production"
TAG="latest"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -p|--platform)
            PLATFORM="$2"
            shift 2
            ;;
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -t|--tag)
            TAG="$2"
            shift 2
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Validate platform
if [ -z "$PLATFORM" ]; then
    print_error "Platform is required. Use -p or --platform option."
    show_usage
    exit 1
fi

# Docker deployment
deploy_docker() {
    print_status "Deploying with Docker..."
    
    # Build Docker image
    print_status "Building Docker image..."
    docker build -t livekit-voice-agent:$TAG .
    
    # Run container
    print_status "Starting container..."
    docker run -d \
        --name livekit-voice-agent \
        -p 8080:8080 \
        --env-file .env \
        --restart unless-stopped \
        livekit-voice-agent:$TAG
    
    print_success "Docker deployment completed!"
    print_status "Application is running on http://localhost:8080"
}

# Vercel deployment (frontend only)
deploy_vercel() {
    print_status "Deploying frontend to Vercel..."
    
    cd agent-starter-react
    
    # Check if Vercel CLI is installed
    if ! command -v vercel &> /dev/null; then
        print_status "Installing Vercel CLI..."
        npm install -g vercel
    fi
    
    # Deploy to Vercel
    vercel --prod
    
    print_success "Vercel deployment completed!"
    cd ..
}

# Railway deployment
deploy_railway() {
    print_status "Deploying to Railway..."
    
    # Check if Railway CLI is installed
    if ! command -v railway &> /dev/null; then
        print_status "Installing Railway CLI..."
        npm install -g @railway/cli
    fi
    
    # Login to Railway
    railway login
    
    # Deploy
    railway up
    
    print_success "Railway deployment completed!"
}

# Heroku deployment
deploy_heroku() {
    print_status "Deploying to Heroku..."
    
    # Check if Heroku CLI is installed
    if ! command -v heroku &> /dev/null; then
        print_error "Heroku CLI is not installed. Please install it from https://devcenter.heroku.com/articles/heroku-cli"
        exit 1
    fi
    
    # Login to Heroku
    heroku login
    
    # Create app if it doesn't exist
    if ! heroku apps:info livekit-voice-agent &> /dev/null; then
        print_status "Creating Heroku app..."
        heroku create livekit-voice-agent
    fi
    
    # Set environment variables
    print_status "Setting environment variables..."
    heroku config:set LIVEKIT_URL=$LIVEKIT_URL
    heroku config:set LIVEKIT_API_KEY=$LIVEKIT_API_KEY
    heroku config:set LIVEKIT_API_SECRET=$LIVEKIT_API_SECRET
    heroku config:set OPENAI_API_KEY=$OPENAI_API_KEY
    
    # Deploy
    print_status "Deploying to Heroku..."
    git push heroku main
    
    print_success "Heroku deployment completed!"
}

# Main deployment function
main() {
    print_status "Starting deployment to $PLATFORM ($ENVIRONMENT environment)..."
    
    # Load environment variables
    if [ -f ".env" ]; then
        source .env
    else
        print_warning ".env file not found. Make sure environment variables are set."
    fi
    
    case $PLATFORM in
        docker)
            deploy_docker
            ;;
        vercel)
            deploy_vercel
            ;;
        railway)
            deploy_railway
            ;;
        heroku)
            deploy_heroku
            ;;
        *)
            print_error "Unsupported platform: $PLATFORM"
            print_status "Supported platforms: docker, vercel, railway, heroku"
            exit 1
            ;;
    esac
    
    print_success "Deployment completed successfully!"
}

# Run main function
main
