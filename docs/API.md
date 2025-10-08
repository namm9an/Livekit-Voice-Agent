# API Documentation

## Overview

The LiveKit Voice Agent provides a RESTful API for managing voice conversations and AI interactions. This document describes the available endpoints, request/response formats, and authentication requirements.

## Base URL

```
http://localhost:8080/api
```

## Authentication

All API requests require authentication using LiveKit API credentials:

```bash
Authorization: Bearer <your-livekit-token>
```

## Endpoints

### 1. Health Check

Check the health status of the API server.

**Endpoint:** `GET /health`

**Response:**
```json
{
  "status": "healthy",
  "timestamp": "2024-01-15T10:30:00Z",
  "version": "1.0.0"
}
```

### 2. Get Connection Details

Retrieve LiveKit connection details for establishing a WebRTC connection.

**Endpoint:** `GET /api/connection-details`

**Query Parameters:**
- `room` (optional): Room name for the voice session
- `participant` (optional): Participant name

**Response:**
```json
{
  "url": "wss://your-livekit-server.com",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "room": "voice-session-123",
  "participant": "user-456"
}
```

### 3. Start Voice Session

Initialize a new voice conversation session.

**Endpoint:** `POST /api/agent/start`

**Request Body:**
```json
{
  "room_name": "voice-session-123",
  "participant_name": "user-456",
  "ai_model": "gpt-4",
  "language": "en-US",
  "settings": {
    "voice_enabled": true,
    "transcription_enabled": true,
    "response_delay": 1000
  }
}
```

**Response:**
```json
{
  "session_id": "session-789",
  "status": "active",
  "connection_details": {
    "url": "wss://your-livekit-server.com",
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "room": "voice-session-123"
  },
  "created_at": "2024-01-15T10:30:00Z"
}
```

### 4. End Voice Session

Terminate an active voice conversation session.

**Endpoint:** `POST /api/agent/stop`

**Request Body:**
```json
{
  "session_id": "session-789"
}
```

**Response:**
```json
{
  "session_id": "session-789",
  "status": "terminated",
  "ended_at": "2024-01-15T10:45:00Z",
  "duration": 900
}
```

### 5. Get Session Status

Retrieve the current status of a voice session.

**Endpoint:** `GET /api/agent/status/{session_id}`

**Response:**
```json
{
  "session_id": "session-789",
  "status": "active",
  "participants": [
    {
      "id": "user-456",
      "name": "John Doe",
      "role": "user",
      "connected_at": "2024-01-15T10:30:00Z"
    },
    {
      "id": "agent-001",
      "name": "AI Assistant",
      "role": "agent",
      "connected_at": "2024-01-15T10:30:05Z"
    }
  ],
  "conversation_stats": {
    "total_messages": 15,
    "user_speak_time": 120,
    "agent_speak_time": 180
  }
}
```

### 6. Get Conversation History

Retrieve the conversation history for a session.

**Endpoint:** `GET /api/agent/history/{session_id}`

**Query Parameters:**
- `limit` (optional): Number of messages to return (default: 50)
- `offset` (optional): Number of messages to skip (default: 0)

**Response:**
```json
{
  "session_id": "session-789",
  "messages": [
    {
      "id": "msg-001",
      "timestamp": "2024-01-15T10:30:10Z",
      "speaker": "user",
      "content": "Hello, how are you today?",
      "type": "text",
      "confidence": 0.95
    },
    {
      "id": "msg-002",
      "timestamp": "2024-01-15T10:30:15Z",
      "speaker": "agent",
      "content": "Hello! I'm doing well, thank you for asking. How can I help you today?",
      "type": "text",
      "confidence": 1.0
    }
  ],
  "total_count": 15,
  "has_more": false
}
```

## WebSocket Events

The API also supports real-time communication via WebSocket connections.

### Connection

Connect to the WebSocket endpoint:

```
wss://your-server.com/ws/agent/{session_id}
```

### Events

#### Client to Server

**audio_data**
```json
{
  "event": "audio_data",
  "data": {
    "audio_chunk": "base64_encoded_audio_data",
    "timestamp": "2024-01-15T10:30:00Z",
    "sample_rate": 16000,
    "channels": 1
  }
}
```

**text_message**
```json
{
  "event": "text_message",
  "data": {
    "message": "Hello, how are you?",
    "timestamp": "2024-01-15T10:30:00Z"
  }
}
```

#### Server to Client

**transcription**
```json
{
  "event": "transcription",
  "data": {
    "text": "Hello, how are you?",
    "confidence": 0.95,
    "is_final": true,
    "timestamp": "2024-01-15T10:30:00Z"
  }
}
```

**ai_response**
```json
{
  "event": "ai_response",
  "data": {
    "text": "Hello! I'm doing well, thank you for asking.",
    "audio_url": "https://your-server.com/audio/response-123.wav",
    "timestamp": "2024-01-15T10:30:05Z"
  }
}
```

**session_status**
```json
{
  "event": "session_status",
  "data": {
    "status": "active",
    "participants": ["user-456", "agent-001"],
    "timestamp": "2024-01-15T10:30:00Z"
  }
}
```

## Error Responses

All endpoints return consistent error responses:

```json
{
  "error": {
    "code": "INVALID_REQUEST",
    "message": "The request is invalid",
    "details": "Missing required field: session_id"
  },
  "timestamp": "2024-01-15T10:30:00Z"
}
```

### Error Codes

- `INVALID_REQUEST`: Request validation failed
- `UNAUTHORIZED`: Authentication required
- `FORBIDDEN`: Insufficient permissions
- `NOT_FOUND`: Resource not found
- `SESSION_EXPIRED`: Voice session has expired
- `RATE_LIMITED`: Too many requests
- `INTERNAL_ERROR`: Server error

## Rate Limiting

API requests are rate limited to prevent abuse:

- **General endpoints**: 100 requests per minute per IP
- **Voice session endpoints**: 10 requests per minute per user
- **WebSocket connections**: 5 concurrent connections per user

Rate limit headers are included in responses:

```
X-RateLimit-Limit: 100
X-RateLimit-Remaining: 95
X-RateLimit-Reset: 1642248600
```

## SDK Examples

### JavaScript/TypeScript

```typescript
import { LiveKit } from 'livekit-client';

const client = new LiveKit({
  apiKey: 'your-api-key',
  baseUrl: 'https://your-server.com/api'
});

// Start a voice session
const session = await client.agent.start({
  roomName: 'voice-session-123',
  participantName: 'user-456',
  aiModel: 'gpt-4'
});

// Connect to the session
await session.connect();
```

### Python

```python
import requests

# Start a voice session
response = requests.post('https://your-server.com/api/agent/start', 
    json={
        'room_name': 'voice-session-123',
        'participant_name': 'user-456',
        'ai_model': 'gpt-4'
    },
    headers={'Authorization': 'Bearer your-token'}
)

session_data = response.json()
```

## Testing

Use the provided Postman collection or curl commands to test the API:

```bash
# Health check
curl -X GET https://your-server.com/health

# Start session
curl -X POST https://your-server.com/api/agent/start \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer your-token" \
  -d '{"room_name": "test-session", "participant_name": "test-user"}'
```
