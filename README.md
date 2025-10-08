# 🎙️ LiveKit Voice Agent

<div align="center">

![LiveKit Logo](https://img.shields.io/badge/LiveKit-Voice%20Agent-blue?style=for-the-badge&logo=livekit)
![React](https://img.shields.io/badge/React-18+-61DAFB?style=for-the-badge&logo=react&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.8+-3776AB?style=for-the-badge&logo=python&logoColor=white)
![TypeScript](https://img.shields.io/badge/TypeScript-5.0+-3178C6?style=for-the-badge&logo=typescript&logoColor=white)

**A sophisticated real-time voice AI agent built with LiveKit, featuring seamless WebRTC communication, intelligent conversation handling, and a modern React frontend.**

[🚀 Live Demo](#-live-demo) • [📖 Documentation](#-documentation) • [🛠️ Installation](#-installation) • [🎯 Features](#-features)

</div>

---

## 🌟 Overview

This project demonstrates a production-ready voice AI agent that combines the power of LiveKit's real-time communication platform with advanced AI capabilities. The system features a Python backend for AI processing and a modern React frontend for user interaction, creating an immersive voice conversation experience.

### 🎯 Key Highlights

- **Real-time Voice Communication**: Powered by LiveKit's WebRTC infrastructure
- **AI-Powered Conversations**: Intelligent response generation and context awareness
- **Modern React Frontend**: Beautiful, responsive UI with TypeScript
- **Scalable Architecture**: Microservices design for production deployment
- **Developer-Friendly**: Comprehensive documentation and easy setup

---

## 🎯 Features

### 🎙️ Voice & Communication
- **Real-time Audio Streaming**: Low-latency voice communication
- **WebRTC Integration**: Browser-native audio/video capabilities
- **Device Management**: Automatic microphone/speaker detection
- **Audio Quality Control**: Adaptive bitrate and noise suppression

### 🤖 AI Capabilities
- **Contextual Conversations**: Maintains conversation context
- **Natural Language Processing**: Advanced speech-to-text and text-to-speech
- **Intelligent Responses**: Dynamic response generation based on user input
- **Multi-turn Dialogues**: Support for complex conversation flows

### 🎨 User Experience
- **Modern UI/UX**: Clean, intuitive interface design
- **Responsive Design**: Works seamlessly across devices
- **Dark/Light Theme**: User preference support
- **Real-time Feedback**: Live transcription and status indicators

### 🔧 Technical Features
- **TypeScript**: Full type safety and better developer experience
- **Component Architecture**: Modular, reusable React components
- **Error Handling**: Comprehensive error management and user feedback
- **Performance Optimization**: Efficient rendering and memory management

---

## 🏗️ Architecture

```mermaid
graph TB
    A[React Frontend] --> B[LiveKit Room]
    B --> C[WebRTC Connection]
    C --> D[Python Backend]
    D --> E[AI Processing]
    E --> F[Response Generation]
    F --> D
    D --> C
    C --> B
    B --> A
    
    subgraph "Frontend Stack"
        A1[React 18]
        A2[TypeScript]
        A3[Tailwind CSS]
        A4[LiveKit SDK]
    end
    
    subgraph "Backend Stack"
        D1[Python 3.8+]
        D2[LiveKit Agent]
        D3[AI Models]
        D4[WebSocket Server]
    end
```

---

## 🛠️ Installation

### Prerequisites

- **Node.js** 18+ and npm/pnpm
- **Python** 3.8+
- **LiveKit Cloud Account** or self-hosted LiveKit server

### Quick Start

1. **Clone the repository**
   ```bash
   git clone https://github.com/namm9an/Livekit-Voice-Agent.git
   cd Livekit-Voice-Agent
   ```

2. **Set up the backend**
   ```bash
   # Create virtual environment
   python -m venv .venv
   source .venv/bin/activate  # On Windows: .venv\Scripts\activate
   
   # Install dependencies
   pip install -r requirements.txt
   
   # Configure environment
   cp .env.example .env
   # Edit .env with your LiveKit credentials
   ```

3. **Set up the frontend**
   ```bash
   cd agent-starter-react
   npm install
   # or
   pnpm install
   ```

4. **Start the development servers**
   ```bash
   # Terminal 1: Start backend
   python server.py
   
   # Terminal 2: Start frontend
   cd agent-starter-react
   npm run dev
   ```

5. **Access the application**
   - Frontend: http://localhost:3000
   - Backend API: http://localhost:8080

---

## ⚙️ Configuration

### Environment Variables

Create a `.env` file in the root directory:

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
DEBUG=true
```

### Frontend Configuration

Update `agent-starter-react/app-config.ts`:

```typescript
export const config = {
  livekit: {
    url: process.env.NEXT_PUBLIC_LIVEKIT_URL,
    apiKey: process.env.NEXT_PUBLIC_LIVEKIT_API_KEY,
  },
  // ... other configurations
};
```

---

## 🚀 Usage

### Basic Voice Conversation

1. **Start a Session**: Click "Start Voice Chat" on the homepage
2. **Grant Permissions**: Allow microphone access when prompted
3. **Begin Speaking**: The AI will respond to your voice input
4. **View Transcription**: See real-time text transcription
5. **End Session**: Click "End Call" to terminate the conversation

### Advanced Features

- **Device Selection**: Choose specific microphone/speaker devices
- **Audio Controls**: Adjust volume and enable/disable features
- **Chat History**: View conversation transcripts
- **Settings**: Customize AI behavior and audio preferences

---

## 📁 Project Structure

```
Livekit-Voice-Agent/
├── 📁 agent-starter-react/          # React frontend application
│   ├── 📁 app/                      # Next.js app directory
│   ├── 📁 components/               # Reusable React components
│   │   ├── 📁 livekit/             # LiveKit-specific components
│   │   └── 📁 ui/                  # UI component library
│   ├── 📁 hooks/                   # Custom React hooks
│   └── 📁 lib/                     # Utility functions and types
├── 📄 server.py                    # Python backend server
├── 📄 add_key.sh                   # Environment setup script
├── 📄 .env.example                 # Environment variables template
└── 📄 README.md                    # Project documentation
```

---

## 🧪 Development

### Running Tests

```bash
# Frontend tests
cd agent-starter-react
npm run test

# Backend tests
python -m pytest tests/
```

### Code Quality

```bash
# Linting
npm run lint
python -m flake8 .

# Type checking
npm run type-check
python -m mypy .
```

### Building for Production

```bash
# Frontend build
cd agent-starter-react
npm run build

# Backend deployment
pip install -r requirements.txt
python server.py
```

---

## 🔧 API Reference

### Backend Endpoints

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/api/connection-details` | GET | Get LiveKit connection details |
| `/health` | GET | Health check endpoint |
| `/api/agent/start` | POST | Initialize voice agent session |

### WebSocket Events

| Event | Direction | Description |
|-------|-----------|-------------|
| `audio_data` | Client → Server | Audio stream data |
| `transcription` | Server → Client | Speech-to-text results |
| `ai_response` | Server → Client | AI-generated responses |
| `session_status` | Bidirectional | Session state updates |

---

## 🚀 Deployment

### Docker Deployment

```bash
# Build and run with Docker Compose
docker-compose up -d
```

### Cloud Deployment

#### Vercel (Frontend)
```bash
cd agent-starter-react
vercel --prod
```

#### Railway/Heroku (Backend)
```bash
# Deploy Python backend
git push heroku main
```

### Environment Setup

1. **LiveKit Cloud**: Set up your LiveKit project
2. **Environment Variables**: Configure all required secrets
3. **Domain Configuration**: Set up custom domains if needed
4. **SSL Certificates**: Ensure HTTPS for production

---

## 🤝 Contributing

We welcome contributions! Please follow these steps:

1. **Fork the repository**
2. **Create a feature branch**: `git checkout -b feature/amazing-feature`
3. **Commit your changes**: `git commit -m 'Add amazing feature'`
4. **Push to the branch**: `git push origin feature/amazing-feature`
5. **Open a Pull Request**

### Development Guidelines

- Follow TypeScript best practices
- Write comprehensive tests
- Update documentation for new features
- Ensure code passes all linting checks

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- **LiveKit Team** for the amazing real-time communication platform
- **OpenAI** for providing powerful AI models
- **React Community** for excellent tooling and ecosystem
- **Contributors** who help improve this project

---

## 📞 Support

- **Documentation**: [LiveKit Docs](https://docs.livekit.io/)
- **Issues**: [GitHub Issues](https://github.com/namm9an/Livekit-Voice-Agent/issues)
- **Discussions**: [GitHub Discussions](https://github.com/namm9an/Livekit-Voice-Agent/discussions)

---

<div align="center">

**⭐ Star this repository if you found it helpful!**

Made with ❤️ by [Naman Moudgill](https://github.com/namm9an)

</div>
