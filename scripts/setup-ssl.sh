#!/bin/bash

# SSL Setup Script for LiveKit Voice Agent
# This script sets up SSL certificates and configures the environment for HTTPS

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

# Default values
DOMAIN="localhost"
CERT_TYPE="self-signed"
ENVIRONMENT="development"

# Function to show usage
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -d, --domain DOMAIN      Domain name for the certificate (default: localhost)"
    echo "  -t, --type TYPE          Certificate type: self-signed, letsencrypt (default: self-signed)"
    echo "  -e, --env ENVIRONMENT    Environment: development, production (default: development)"
    echo "  -h, --help               Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 --domain localhost --type self-signed --env development"
    echo "  $0 --domain yourdomain.com --type letsencrypt --env production"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -d|--domain)
            DOMAIN="$2"
            shift 2
            ;;
        -t|--type)
            CERT_TYPE="$2"
            shift 2
            ;;
        -e|--env)
            ENVIRONMENT="$2"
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

print_status "Setting up SSL for LiveKit Voice Agent"
print_status "Domain: $DOMAIN"
print_status "Certificate Type: $CERT_TYPE"
print_status "Environment: $ENVIRONMENT"

# Create necessary directories
mkdir -p ssl
mkdir -p nginx
mkdir -p logs

# Generate SSL certificates
print_status "Generating SSL certificates..."
./scripts/generate-ssl.sh --domain "$DOMAIN" --type "$CERT_TYPE" --output ./ssl

# Generate DH parameters for stronger SSL
print_status "Generating DH parameters..."
if [[ ! -f ssl/dhparam.pem ]]; then
    openssl dhparam -out ssl/dhparam.pem 2048
    print_success "DH parameters generated"
else
    print_status "DH parameters already exist"
fi

# Update environment configuration
print_status "Updating environment configuration..."

# Create production environment file
if [[ "$ENVIRONMENT" == "production" ]]; then
    cat > .env.production << EOF
# Production Environment Configuration
NODE_ENV=production
LIVEKIT_URL=wss://$DOMAIN
LIVEKIT_API_KEY=your-production-api-key
LIVEKIT_API_SECRET=your-production-api-secret
OPENAI_API_KEY=your-openai-key
PORT=8080
DEBUG=false
SSL_ENABLED=true
SSL_CERT_PATH=./ssl/server.crt
SSL_KEY_PATH=./ssl/server.key
EOF
    print_success "Production environment file created"
fi

# Create development environment file
cat > .env.development << EOF
# Development Environment Configuration
NODE_ENV=development
LIVEKIT_URL=wss://$DOMAIN:7880
LIVEKIT_API_KEY=devkey
LIVEKIT_API_SECRET=secret
OPENAI_API_KEY=your-openai-key
PORT=8080
DEBUG=true
SSL_ENABLED=true
SSL_CERT_PATH=./ssl/server.crt
SSL_KEY_PATH=./ssl/server.key
EOF
print_success "Development environment file created"

# Update .env file
if [[ "$ENVIRONMENT" == "production" ]]; then
    cp .env.production .env
else
    cp .env.development .env
fi

# Build frontend for production
if [[ "$ENVIRONMENT" == "production" ]]; then
    print_status "Building frontend for production..."
    cd agent-starter-react
    npm run build
    cd ..
    print_success "Frontend built for production"
fi

# Create SSL setup completion file
cat > ssl/setup-complete.txt << EOF
SSL Setup Complete
==================

Domain: $DOMAIN
Certificate Type: $CERT_TYPE
Environment: $ENVIRONMENT
Setup Date: $(date)

Files Created:
- ssl/server.crt (Certificate)
- ssl/server.key (Private Key)
- ssl/server.pem (Combined)
- ssl/dhparam.pem (DH Parameters)
- nginx/nginx.conf (Nginx Configuration)
- .env (Environment Configuration)

Next Steps:
1. Review and update .env file with your actual API keys
2. Start the services: docker-compose up -d
3. Test HTTPS access: https://$DOMAIN
4. Set up certificate renewal (for Let's Encrypt)

Security Notes:
- Keep private keys secure
- Regularly update certificates
- Monitor SSL certificate expiration
- Use strong passwords in production
EOF

print_success "SSL setup completed successfully!"
print_status "SSL files created in: ./ssl/"
print_status "Nginx configuration: ./nginx/nginx.conf"
print_status "Environment file: .env"

# Display next steps
echo ""
print_status "Next Steps:"
print_status "1. Update .env file with your actual API keys"
print_status "2. Start the services:"
print_status "   docker-compose up -d"
print_status "3. Test your application:"
print_status "   https://$DOMAIN (HTTPS)"
print_status "   http://$DOMAIN (redirects to HTTPS)"

if [[ "$CERT_TYPE" == "self-signed" ]]; then
    print_warning "Note: Self-signed certificates will show security warnings in browsers."
    print_warning "For production, consider using Let's Encrypt or a commercial CA."
fi

if [[ "$ENVIRONMENT" == "development" ]]; then
    print_status "Development mode: You can also run without Docker:"
    print_status "  ./run.sh"
fi
