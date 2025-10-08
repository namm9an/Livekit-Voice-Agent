# Deployment Guide

This guide covers various deployment options for the LiveKit Voice Agent, from local development to production environments.

## Table of Contents

- [Prerequisites](#prerequisites)
- [Local Development](#local-development)
- [Docker Deployment](#docker-deployment)
- [Cloud Deployment](#cloud-deployment)
- [Environment Configuration](#environment-configuration)
- [Monitoring and Logging](#monitoring-and-logging)
- [Troubleshooting](#troubleshooting)

## Prerequisites

Before deploying, ensure you have:

- **LiveKit Cloud Account** or self-hosted LiveKit server
- **OpenAI API Key** for AI functionality
- **Domain name** (for production deployments)
- **SSL Certificate** (for HTTPS in production)

## Local Development

### Quick Start

1. **Clone and setup**
   ```bash
   git clone https://github.com/namm9an/Livekit-Voice-Agent.git
   cd Livekit-Voice-Agent
   ./scripts/setup.sh
   ```

2. **Configure environment**
   ```bash
   cp .env.example .env
   # Edit .env with your credentials
   ```

3. **Start services**
   ```bash
   # Terminal 1: Backend
   python server.py
   
   # Terminal 2: Frontend
   cd agent-starter-react
   npm run dev
   ```

4. **Access application**
   - Frontend: http://localhost:3000
   - Backend: http://localhost:8080

## Docker Deployment

### Single Container

```bash
# Build and run
docker build -t livekit-voice-agent .
docker run -p 8080:8080 --env-file .env livekit-voice-agent
```

### Docker Compose

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

### Production Docker Setup

```yaml
# docker-compose.prod.yml
version: '3.8'

services:
  voice-agent:
    build: .
    ports:
      - "8080:8080"
    environment:
      - LIVEKIT_URL=${LIVEKIT_URL}
      - LIVEKIT_API_KEY=${LIVEKIT_API_KEY}
      - LIVEKIT_API_SECRET=${LIVEKIT_API_SECRET}
      - OPENAI_API_KEY=${OPENAI_API_KEY}
      - NODE_ENV=production
    volumes:
      - ./logs:/app/logs
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
      - ./ssl:/etc/nginx/ssl:ro
    depends_on:
      - voice-agent
    restart: unless-stopped
```

## Cloud Deployment

### Vercel (Frontend)

1. **Install Vercel CLI**
   ```bash
   npm install -g vercel
   ```

2. **Deploy frontend**
   ```bash
   cd agent-starter-react
   vercel --prod
   ```

3. **Configure environment variables**
   ```bash
   vercel env add NEXT_PUBLIC_LIVEKIT_URL
   vercel env add NEXT_PUBLIC_LIVEKIT_API_KEY
   ```

### Railway (Full Stack)

1. **Connect repository**
   - Go to [Railway](https://railway.app)
   - Connect your GitHub repository
   - Select the project

2. **Configure environment**
   ```bash
   railway variables set LIVEKIT_URL=wss://your-livekit-server.com
   railway variables set LIVEKIT_API_KEY=your-api-key
   railway variables set LIVEKIT_API_SECRET=your-api-secret
   railway variables set OPENAI_API_KEY=your-openai-key
   ```

3. **Deploy**
   ```bash
   railway up
   ```

### Heroku (Backend)

1. **Create Heroku app**
   ```bash
   heroku create livekit-voice-agent
   ```

2. **Set environment variables**
   ```bash
   heroku config:set LIVEKIT_URL=wss://your-livekit-server.com
   heroku config:set LIVEKIT_API_KEY=your-api-key
   heroku config:set LIVEKIT_API_SECRET=your-api-secret
   heroku config:set OPENAI_API_KEY=your-openai-key
   ```

3. **Deploy**
   ```bash
   git push heroku main
   ```

### AWS (Production)

#### Using ECS with Fargate

1. **Create ECS cluster**
   ```bash
   aws ecs create-cluster --cluster-name livekit-voice-agent
   ```

2. **Build and push Docker image**
   ```bash
   aws ecr create-repository --repository-name livekit-voice-agent
   docker build -t livekit-voice-agent .
   docker tag livekit-voice-agent:latest 123456789.dkr.ecr.us-east-1.amazonaws.com/livekit-voice-agent:latest
   docker push 123456789.dkr.ecr.us-east-1.amazonaws.com/livekit-voice-agent:latest
   ```

3. **Create task definition**
   ```json
   {
     "family": "livekit-voice-agent",
     "networkMode": "awsvpc",
     "requiresCompatibilities": ["FARGATE"],
     "cpu": "512",
     "memory": "1024",
     "executionRoleArn": "arn:aws:iam::123456789:role/ecsTaskExecutionRole",
     "containerDefinitions": [
       {
         "name": "voice-agent",
         "image": "123456789.dkr.ecr.us-east-1.amazonaws.com/livekit-voice-agent:latest",
         "portMappings": [
           {
             "containerPort": 8080,
             "protocol": "tcp"
           }
         ],
         "environment": [
           {
             "name": "LIVEKIT_URL",
             "value": "wss://your-livekit-server.com"
           }
         ],
         "logConfiguration": {
           "logDriver": "awslogs",
           "options": {
             "awslogs-group": "/ecs/livekit-voice-agent",
             "awslogs-region": "us-east-1",
             "awslogs-stream-prefix": "ecs"
           }
         }
       }
     ]
   }
   ```

## Environment Configuration

### Required Variables

```env
# LiveKit Configuration
LIVEKIT_URL=wss://your-livekit-server.com
LIVEKIT_API_KEY=your-api-key
LIVEKIT_API_SECRET=your-api-secret

# AI Configuration
OPENAI_API_KEY=your-openai-key
MODEL_NAME=gpt-4

# Server Configuration
PORT=8080
NODE_ENV=production
DEBUG=false

# Optional: Redis for session management
REDIS_URL=redis://localhost:6379

# Optional: Database
DATABASE_URL=postgresql://user:password@localhost:5432/voice_agent
```

### Frontend Variables

```env
# Next.js public variables
NEXT_PUBLIC_LIVEKIT_URL=wss://your-livekit-server.com
NEXT_PUBLIC_LIVEKIT_API_KEY=your-api-key
NEXT_PUBLIC_API_URL=https://your-backend.com/api
```

## Monitoring and Logging

### Application Logs

```python
# server.py
import logging
import sys

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('logs/app.log'),
        logging.StreamHandler(sys.stdout)
    ]
)
```

### Health Checks

```python
@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "timestamp": datetime.utcnow().isoformat(),
        "version": "1.0.0"
    }
```

### Metrics Collection

```python
# Add Prometheus metrics
from prometheus_client import Counter, Histogram, generate_latest

REQUEST_COUNT = Counter('http_requests_total', 'Total HTTP requests', ['method', 'endpoint'])
REQUEST_DURATION = Histogram('http_request_duration_seconds', 'HTTP request duration')

@app.middleware("http")
async def metrics_middleware(request: Request, call_next):
    start_time = time.time()
    response = await call_next(request)
    REQUEST_COUNT.labels(method=request.method, endpoint=request.url.path).inc()
    REQUEST_DURATION.observe(time.time() - start_time)
    return response
```

## Troubleshooting

### Common Issues

#### 1. WebRTC Connection Failed

**Symptoms:** Cannot establish voice connection
**Solutions:**
- Check LiveKit server URL and credentials
- Verify firewall settings allow WebRTC traffic
- Ensure HTTPS is used in production

#### 2. Audio Not Working

**Symptoms:** No audio input/output
**Solutions:**
- Check browser permissions for microphone access
- Verify audio device selection
- Test with different browsers

#### 3. AI Responses Not Generated

**Symptoms:** No AI responses to voice input
**Solutions:**
- Verify OpenAI API key is valid
- Check API rate limits
- Review server logs for errors

#### 4. High Latency

**Symptoms:** Delayed voice responses
**Solutions:**
- Use geographically close LiveKit server
- Optimize audio codec settings
- Check network connectivity

### Debug Mode

Enable debug logging:

```env
DEBUG=true
LOG_LEVEL=DEBUG
```

### Performance Optimization

1. **Audio Processing**
   ```python
   # Optimize audio buffer size
   AUDIO_BUFFER_SIZE = 1024
   SAMPLE_RATE = 16000
   ```

2. **Connection Pooling**
   ```python
   # Use connection pooling for external APIs
   import httpx
   
   async with httpx.AsyncClient(
       limits=httpx.Limits(max_keepalive_connections=20, max_connections=100)
   ) as client:
       # Make requests
   ```

3. **Caching**
   ```python
   # Add Redis caching
   import redis
   
   redis_client = redis.Redis(host='localhost', port=6379, db=0)
   ```

## Security Considerations

### Production Security

1. **HTTPS Only**
   - Use SSL certificates for all production deployments
   - Redirect HTTP to HTTPS

2. **API Key Management**
   - Store secrets in environment variables
   - Use secret management services (AWS Secrets Manager, etc.)

3. **Rate Limiting**
   ```python
   from slowapi import Limiter
   
   limiter = Limiter(key_func=get_remote_address)
   
   @app.post("/api/agent/start")
   @limiter.limit("10/minute")
   async def start_agent(request: Request):
       # Implementation
   ```

4. **Input Validation**
   ```python
   from pydantic import BaseModel, validator
   
   class StartSessionRequest(BaseModel):
       room_name: str
       participant_name: str
       
       @validator('room_name')
       def validate_room_name(cls, v):
           if not v or len(v) > 50:
               raise ValueError('Invalid room name')
           return v
   ```

## Backup and Recovery

### Database Backups

```bash
# PostgreSQL backup
pg_dump -h localhost -U username -d voice_agent > backup.sql

# Restore
psql -h localhost -U username -d voice_agent < backup.sql
```

### Configuration Backups

```bash
# Backup environment files
tar -czf config-backup.tar.gz .env docker-compose.yml nginx.conf
```

## Scaling Considerations

### Horizontal Scaling

1. **Load Balancer Configuration**
   ```nginx
   upstream voice_agent {
       server voice-agent-1:8080;
       server voice-agent-2:8080;
       server voice-agent-3:8080;
   }
   ```

2. **Session Management**
   - Use Redis for shared session storage
   - Implement sticky sessions for WebSocket connections

3. **Database Scaling**
   - Use read replicas for read-heavy operations
   - Implement connection pooling

### Vertical Scaling

1. **Resource Monitoring**
   - Monitor CPU and memory usage
   - Set up auto-scaling based on metrics

2. **Performance Tuning**
   - Optimize audio processing algorithms
   - Use async/await for I/O operations
   - Implement connection pooling
