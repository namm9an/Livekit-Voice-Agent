#!/bin/bash

# SSL Certificate Generation Script for LiveKit Voice Agent
# This script generates self-signed certificates for development and production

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
DAYS=365
CERT_TYPE="self-signed"
OUTPUT_DIR="./ssl"
COUNTRY="US"
STATE="California"
CITY="San Francisco"
ORG="LiveKit Voice Agent"
EMAIL="admin@example.com"

# Function to show usage
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -d, --domain DOMAIN      Domain name for the certificate (default: localhost)"
    echo "  -t, --type TYPE          Certificate type: self-signed, letsencrypt (default: self-signed)"
    echo "  -o, --output DIR         Output directory for certificates (default: ./ssl)"
    echo "  -d, --days DAYS          Certificate validity in days (default: 365)"
    echo "  -c, --country COUNTRY    Country code (default: US)"
    echo "  -s, --state STATE        State/Province (default: California)"
    echo "  -l, --city CITY          City (default: San Francisco)"
    echo "  -r, --org ORG            Organization (default: LiveKit Voice Agent)"
    echo "  -e, --email EMAIL        Email address (default: admin@example.com)"
    echo "  -h, --help               Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 --domain localhost --type self-signed"
    echo "  $0 --domain yourdomain.com --type letsencrypt"
    echo "  $0 -d voiceagent.example.com -t self-signed -o ./certs"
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
        -o|--output)
            OUTPUT_DIR="$2"
            shift 2
            ;;
        --days)
            DAYS="$2"
            shift 2
            ;;
        -c|--country)
            COUNTRY="$2"
            shift 2
            ;;
        -s|--state)
            STATE="$2"
            shift 2
            ;;
        -l|--city)
            CITY="$2"
            shift 2
            ;;
        -r|--org)
            ORG="$2"
            shift 2
            ;;
        -e|--email)
            EMAIL="$2"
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

# Validate certificate type
if [[ "$CERT_TYPE" != "self-signed" && "$CERT_TYPE" != "letsencrypt" ]]; then
    print_error "Invalid certificate type: $CERT_TYPE"
    print_status "Supported types: self-signed, letsencrypt"
    exit 1
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"

print_status "Generating SSL certificates for domain: $DOMAIN"
print_status "Certificate type: $CERT_TYPE"
print_status "Output directory: $OUTPUT_DIR"

if [[ "$CERT_TYPE" == "self-signed" ]]; then
    generate_self_signed() {
        print_status "Generating self-signed certificate..."
        
        # Create private key
        openssl genrsa -out "$OUTPUT_DIR/server.key" 2048
        
        # Create certificate signing request
        openssl req -new -key "$OUTPUT_DIR/server.key" -out "$OUTPUT_DIR/server.csr" \
            -subj "/C=$COUNTRY/ST=$STATE/L=$CITY/O=$ORG/OU=IT Department/CN=$DOMAIN/emailAddress=$EMAIL"
        
        # Create self-signed certificate
        openssl x509 -req -days $DAYS -in "$OUTPUT_DIR/server.csr" \
            -signkey "$OUTPUT_DIR/server.key" -out "$OUTPUT_DIR/server.crt" \
            -extensions v3_req -extfile <(
                echo "[req]"
                echo "distinguished_name = req_distinguished_name"
                echo "req_extensions = v3_req"
                echo "prompt = no"
                echo ""
                echo "[req_distinguished_name]"
                echo "C = $COUNTRY"
                echo "ST = $STATE"
                echo "L = $CITY"
                echo "O = $ORG"
                echo "OU = IT Department"
                echo "CN = $DOMAIN"
                echo "emailAddress = $EMAIL"
                echo ""
                echo "[v3_req]"
                echo "basicConstraints = CA:FALSE"
                echo "keyUsage = nonRepudiation, digitalSignature, keyEncipherment"
                echo "subjectAltName = @alt_names"
                echo ""
                echo "[alt_names]"
                echo "DNS.1 = $DOMAIN"
                echo "DNS.2 = *.$DOMAIN"
                echo "IP.1 = 127.0.0.1"
                echo "IP.2 = ::1"
            )
        
        # Create combined certificate file for some applications
        cat "$OUTPUT_DIR/server.crt" "$OUTPUT_DIR/server.key" > "$OUTPUT_DIR/server.pem"
        
        # Set proper permissions
        chmod 600 "$OUTPUT_DIR/server.key"
        chmod 644 "$OUTPUT_DIR/server.crt"
        chmod 644 "$OUTPUT_DIR/server.pem"
        
        print_success "Self-signed certificate generated successfully!"
    }
    
    generate_self_signed

elif [[ "$CERT_TYPE" == "letsencrypt" ]]; then
    generate_letsencrypt() {
        print_status "Generating Let's Encrypt certificate..."
        
        # Check if certbot is installed
        if ! command -v certbot &> /dev/null; then
            print_error "certbot is not installed. Please install it first:"
            print_status "Ubuntu/Debian: sudo apt-get install certbot"
            print_status "macOS: brew install certbot"
            print_status "Or visit: https://certbot.eff.org/"
            exit 1
        fi
        
        # Generate Let's Encrypt certificate
        certbot certonly --standalone \
            --email "$EMAIL" \
            --agree-tos \
            --no-eff-email \
            --domains "$DOMAIN" \
            --cert-path "$OUTPUT_DIR/server.crt" \
            --key-path "$OUTPUT_DIR/server.key" \
            --fullchain-path "$OUTPUT_DIR/fullchain.crt"
        
        # Create combined certificate file
        cat "$OUTPUT_DIR/fullchain.crt" "$OUTPUT_DIR/server.key" > "$OUTPUT_DIR/server.pem"
        
        # Set proper permissions
        chmod 600 "$OUTPUT_DIR/server.key"
        chmod 644 "$OUTPUT_DIR/server.crt"
        chmod 644 "$OUTPUT_DIR/fullchain.crt"
        chmod 644 "$OUTPUT_DIR/server.pem"
        
        print_success "Let's Encrypt certificate generated successfully!"
        print_warning "Remember to set up automatic renewal with: certbot renew --dry-run"
    }
    
    generate_letsencrypt
fi

# Create certificate info file
cat > "$OUTPUT_DIR/certificate-info.txt" << EOF
SSL Certificate Information
==========================

Domain: $DOMAIN
Type: $CERT_TYPE
Generated: $(date)
Valid for: $DAYS days
Organization: $ORG
Country: $COUNTRY
State: $STATE
City: $CITY
Email: $EMAIL

Files Generated:
- server.key: Private key
- server.crt: Certificate file
- server.pem: Combined certificate and key
- server.csr: Certificate signing request (self-signed only)
- fullchain.crt: Full certificate chain (Let's Encrypt only)

Usage:
- Nginx: Use server.crt and server.key
- Apache: Use server.crt and server.key
- Node.js: Use server.pem
- Docker: Mount the ssl directory

Security Notes:
- Keep server.key secure and never share it
- Use strong passwords for private keys in production
- Regularly renew certificates before expiration
- Consider using Let's Encrypt for production deployments
EOF

print_success "Certificate generation completed!"
print_status "Certificate files created in: $OUTPUT_DIR"
print_status "Certificate info saved to: $OUTPUT_DIR/certificate-info.txt"

# Display certificate information
print_status "Certificate Details:"
openssl x509 -in "$OUTPUT_DIR/server.crt" -text -noout | grep -E "(Subject:|Issuer:|Not Before|Not After|DNS:|IP Address:)"

echo ""
print_status "Next steps:"
print_status "1. Configure your web server to use these certificates"
print_status "2. Update your application to use HTTPS"
print_status "3. Test the SSL configuration"
print_status "4. Set up certificate renewal (for Let's Encrypt)"

if [[ "$CERT_TYPE" == "self-signed" ]]; then
    print_warning "Note: Self-signed certificates will show security warnings in browsers."
    print_warning "For production, consider using Let's Encrypt or a commercial CA."
fi
