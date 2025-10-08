#!/bin/bash

# LiveKit Voice Agent Setup Script
# This script automates the setup process for the LiveKit Voice Agent project

set -e

echo "🎙️ LiveKit Voice Agent Setup"
echo "============================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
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

# Check if required tools are installed
check_requirements() {
    print_status "Checking system requirements..."
    
    # Check Node.js
    if ! command -v node &> /dev/null; then
        print_error "Node.js is not installed. Please install Node.js 18+ from https://nodejs.org/"
        exit 1
    fi
    
    NODE_VERSION=$(node --version | cut -d'v' -f2 | cut -d'.' -f1)
    if [ "$NODE_VERSION" -lt 18 ]; then
        print_error "Node.js version 18+ is required. Current version: $(node --version)"
        exit 1
    fi
    
    # Check Python
    if ! command -v python3 &> /dev/null; then
        print_error "Python 3 is not installed. Please install Python 3.8+ from https://python.org/"
        exit 1
    fi
    
    PYTHON_VERSION=$(python3 --version | cut -d' ' -f2 | cut -d'.' -f1,2)
    if [ "$(echo "$PYTHON_VERSION < 3.8" | bc -l)" -eq 1 ]; then
        print_error "Python 3.8+ is required. Current version: $(python3 --version)"
        exit 1
    fi
    
    # Check pip
    if ! command -v pip3 &> /dev/null; then
        print_error "pip3 is not installed. Please install pip for Python 3."
        exit 1
    fi
    
    print_success "All system requirements met!"
}

# Setup Python environment
setup_python_env() {
    print_status "Setting up Python environment..."
    
    # Create virtual environment if it doesn't exist
    if [ ! -d ".venv" ]; then
        python3 -m venv .venv
        print_success "Created Python virtual environment"
    fi
    
    # Activate virtual environment
    source .venv/bin/activate
    
    # Upgrade pip
    pip install --upgrade pip
    
    # Install requirements
    if [ -f "requirements.txt" ]; then
        pip install -r requirements.txt
        print_success "Installed Python dependencies"
    else
        print_warning "requirements.txt not found, skipping Python dependencies"
    fi
}

# Setup Node.js environment
setup_node_env() {
    print_status "Setting up Node.js environment..."
    
    cd agent-starter-react
    
    # Install dependencies
    if [ -f "package.json" ]; then
        if command -v pnpm &> /dev/null; then
            pnpm install
            print_success "Installed Node.js dependencies with pnpm"
        else
            npm install
            print_success "Installed Node.js dependencies with npm"
        fi
    else
        print_warning "package.json not found in agent-starter-react directory"
    fi
    
    cd ..
}

# Setup environment variables
setup_env() {
    print_status "Setting up environment variables..."
    
    if [ ! -f ".env" ]; then
        if [ -f ".env.example" ]; then
            cp .env.example .env
            print_success "Created .env file from template"
            print_warning "Please edit .env file with your LiveKit credentials"
        else
            print_warning ".env.example not found, creating basic .env file"
            cat > .env << EOF
# LiveKit Configuration
LIVEKIT_URL=wss://your-livekit-server.com
LIVEKIT_API_KEY=your-api-key
LIVEKIT_API_SECRET=your-api-secret

# AI Configuration
OPENAI_API_KEY=your-openai-key
MODEL_NAME=gpt-4

# Server Configuration
PORT=8080
DEBUG=true
EOF
        fi
    else
        print_success ".env file already exists"
    fi
}

# Main setup function
main() {
    echo "Starting setup process..."
    echo ""
    
    check_requirements
    setup_python_env
    setup_node_env
    setup_env
    
    echo ""
    print_success "Setup completed successfully!"
    echo ""
    echo "Next steps:"
    echo "1. Edit .env file with your LiveKit credentials"
    echo "2. Start the backend: python server.py"
    echo "3. Start the frontend: cd agent-starter-react && npm run dev"
    echo ""
    echo "For more information, see README.md"
}

# Run main function
main "$@"
