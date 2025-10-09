# SSL Certificate Setup Guide

This guide explains how to set up SSL certificates for the LiveKit Voice Agent to enable HTTPS support in production deployments.

## Table of Contents

- [Overview](#overview)
- [Quick Start](#quick-start)
- [Certificate Types](#certificate-types)
- [Manual Setup](#manual-setup)
- [Production Deployment](#production-deployment)
- [Troubleshooting](#troubleshooting)
- [Security Best Practices](#security-best-practices)

## Overview

SSL certificates are essential for secure HTTPS communication in production environments. This project supports both self-signed certificates (for development) and Let's Encrypt certificates (for production).

### What SSL Provides

- **Encryption**: Secure data transmission between client and server
- **Authentication**: Verifies server identity
- **Data Integrity**: Ensures data hasn't been tampered with
- **Trust**: Browser trust indicators for users

## Quick Start

### Automated Setup

The easiest way to set up SSL is using the provided scripts:

```bash
# For development (self-signed certificate)
./scripts/setup-ssl.sh --domain localhost --type self-signed --env development

# For production (Let's Encrypt certificate)
./scripts/setup-ssl.sh --domain yourdomain.com --type letsencrypt --env production
```

### Manual Certificate Generation

If you prefer to generate certificates manually:

```bash
# Generate self-signed certificate
./scripts/generate-ssl.sh --domain yourdomain.com --type self-signed

# Generate Let's Encrypt certificate
./scripts/generate-ssl.sh --domain yourdomain.com --type letsencrypt
```

## Certificate Types

### Self-Signed Certificates

**Use Case**: Development and testing
**Pros**: 
- Free and easy to generate
- No external dependencies
- Works immediately

**Cons**:
- Browser security warnings
- Not trusted by default
- Not suitable for production

**Generation**:
```bash
./scripts/generate-ssl.sh --domain localhost --type self-signed
```

### Let's Encrypt Certificates

**Use Case**: Production deployments
**Pros**:
- Free and trusted by browsers
- Automatic renewal support
- Industry standard

**Cons**:
- Requires domain validation
- Needs public internet access
- 90-day expiration (auto-renewable)

**Prerequisites**:
- Domain name pointing to your server
- Port 80 accessible from internet
- Certbot installed

**Generation**:
```bash
# Install certbot first
sudo apt-get install certbot  # Ubuntu/Debian
brew install certbot          # macOS

# Generate certificate
./scripts/generate-ssl.sh --domain yourdomain.com --type letsencrypt
```

## Manual Setup

### Step 1: Create SSL Directory

```bash
mkdir -p ssl
```

### Step 2: Generate Private Key

```bash
openssl genrsa -out ssl/server.key 2048
```

### Step 3: Create Certificate Signing Request

```bash
openssl req -new -key ssl/server.key -out ssl/server.csr \
    -subj "/C=US/ST=California/L=San Francisco/O=Your Organization/CN=yourdomain.com"
```

### Step 4: Generate Self-Signed Certificate

```bash
openssl x509 -req -days 365 -in ssl/server.csr \
    -signkey ssl/server.key -out ssl/server.crt
```

### Step 5: Create Combined Certificate

```bash
cat ssl/server.crt ssl/server.key > ssl/server.pem
```

### Step 6: Generate DH Parameters

```bash
openssl dhparam -out ssl/dhparam.pem 2048
```

### Step 7: Set Proper Permissions

```bash
chmod 600 ssl/server.key
chmod 644 ssl/server.crt
chmod 644 ssl/server.pem
```

## Production Deployment

### Using Docker Compose

1. **Set up SSL certificates**:
   ```bash
   ./scripts/setup-ssl.sh --domain yourdomain.com --type letsencrypt --env production
   ```

2. **Update environment variables**:
   ```bash
   # Edit .env file with your production values
   nano .env
   ```

3. **Start services**:
   ```bash
   docker-compose up -d
   ```

4. **Verify HTTPS**:
   ```bash
   curl -I https://yourdomain.com
   ```

### Using Cloud Providers

#### AWS (EC2 + Route 53)

1. **Launch EC2 instance** with security groups allowing ports 80, 443
2. **Point domain** to EC2 instance using Route 53
3. **Run setup script**:
   ```bash
   ./scripts/setup-ssl.sh --domain yourdomain.com --type letsencrypt --env production
   ```

#### DigitalOcean

1. **Create droplet** with Docker pre-installed
2. **Configure domain** DNS to point to droplet
3. **Run setup**:
   ```bash
   ./scripts/setup-ssl.sh --domain yourdomain.com --type letsencrypt --env production
   ```

#### Railway

1. **Deploy using Railway CLI**:
   ```bash
   railway login
   railway up
   ```

2. **Configure custom domain** in Railway dashboard
3. **SSL is automatically handled** by Railway

### Nginx Configuration

The project includes a production-ready Nginx configuration with:

- **HTTP to HTTPS redirect**
- **SSL termination**
- **Security headers**
- **Rate limiting**
- **WebSocket proxy support**

Key features:
```nginx
# SSL Configuration
ssl_protocols TLSv1.2 TLSv1.3;
ssl_ciphers ECDHE-RSA-AES128-GCM-SHA256:ECDHE-RSA-AES256-GCM-SHA384;
ssl_prefer_server_ciphers off;

# Security Headers
add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
add_header X-Frame-Options DENY;
add_header X-Content-Type-Options nosniff;
```

## Troubleshooting

### Common Issues

#### 1. Certificate Not Trusted

**Problem**: Browser shows "Not Secure" warning
**Solution**: 
- For development: Accept the self-signed certificate
- For production: Use Let's Encrypt or commercial CA

#### 2. Let's Encrypt Validation Failed

**Problem**: Domain validation fails
**Solutions**:
- Ensure domain points to your server
- Check firewall allows port 80
- Verify DNS propagation

#### 3. SSL Handshake Failed

**Problem**: Connection refused or handshake error
**Solutions**:
- Check certificate file paths
- Verify private key matches certificate
- Ensure proper file permissions

#### 4. Mixed Content Warnings

**Problem**: HTTP resources on HTTPS page
**Solutions**:
- Update all URLs to use HTTPS
- Use relative URLs where possible
- Check API endpoints use HTTPS

### Debug Commands

```bash
# Test SSL certificate
openssl x509 -in ssl/server.crt -text -noout

# Check certificate validity
openssl x509 -in ssl/server.crt -dates -noout

# Test SSL connection
openssl s_client -connect yourdomain.com:443 -servername yourdomain.com

# Check certificate chain
curl -I https://yourdomain.com

# Verify Nginx configuration
nginx -t

# Check SSL rating
# Visit: https://www.ssllabs.com/ssltest/
```

## Security Best Practices

### Certificate Management

1. **Use strong private keys** (2048-bit minimum)
2. **Set proper file permissions**:
   ```bash
   chmod 600 ssl/server.key
   chmod 644 ssl/server.crt
   ```
3. **Regular renewal** (automated for Let's Encrypt)
4. **Monitor expiration** dates

### Server Configuration

1. **Use modern TLS versions** (1.2+)
2. **Enable HSTS** headers
3. **Implement perfect forward secrecy**
4. **Use strong cipher suites**

### Environment Security

1. **Secure private keys**:
   ```bash
   # Never commit private keys to version control
   echo "ssl/" >> .gitignore
   ```

2. **Use environment variables** for sensitive data
3. **Regular security updates**
4. **Monitor SSL/TLS vulnerabilities**

### Monitoring

1. **Certificate expiration monitoring**
2. **SSL/TLS vulnerability scanning**
3. **Performance monitoring**
4. **Security header validation**

## Certificate Renewal

### Let's Encrypt Auto-Renewal

Set up automatic renewal with cron:

```bash
# Add to crontab
0 12 * * * /usr/bin/certbot renew --quiet --reload-hook "docker-compose restart nginx"
```

### Manual Renewal

```bash
# Renew Let's Encrypt certificate
certbot renew

# Restart services
docker-compose restart nginx
```

## Testing SSL Configuration

### Online Tools

- **SSL Labs**: https://www.ssllabs.com/ssltest/
- **SSL Checker**: https://www.sslshopper.com/ssl-checker.html
- **Mozilla Observatory**: https://observatory.mozilla.org/

### Local Testing

```bash
# Test with curl
curl -I https://yourdomain.com

# Test with openssl
openssl s_client -connect yourdomain.com:443

# Test certificate chain
curl -vI https://yourdomain.com 2>&1 | grep -i ssl
```

## Environment Variables

### SSL Configuration

```env
# SSL Settings
SSL_ENABLED=true
SSL_CERT_PATH=./ssl/server.crt
SSL_KEY_PATH=./ssl/server.key
SSL_CA_PATH=./ssl/ca.crt

# LiveKit SSL
LIVEKIT_URL=wss://yourdomain.com
LIVEKIT_API_KEY=your-api-key
LIVEKIT_API_SECRET=your-api-secret
```

### Production Checklist

- [ ] SSL certificates generated and installed
- [ ] HTTPS redirect configured
- [ ] Security headers implemented
- [ ] Certificate renewal automated
- [ ] SSL configuration tested
- [ ] Performance optimized
- [ ] Monitoring configured
- [ ] Backup procedures in place

## Support

For SSL-related issues:

1. **Check logs**: `docker-compose logs nginx`
2. **Verify configuration**: `nginx -t`
3. **Test connectivity**: `curl -I https://yourdomain.com`
4. **Review documentation**: [Nginx SSL](https://nginx.org/en/docs/http/configuring_https_servers.html)
5. **Community support**: [GitHub Issues](https://github.com/namm9an/Livekit-Voice-Agent/issues)

Remember: SSL is critical for production deployments. Always test thoroughly before going live!
