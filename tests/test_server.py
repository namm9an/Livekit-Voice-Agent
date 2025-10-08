"""
Test suite for the LiveKit Voice Agent server
"""

import pytest
import asyncio
import json
from unittest.mock import Mock, patch, AsyncMock
from fastapi.testclient import TestClient
import sys
import os

# Add the parent directory to the path to import server
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from server import app, VoiceAgent

class TestVoiceAgent:
    """Test cases for VoiceAgent class"""
    
    @pytest.fixture
    def voice_agent(self):
        """Create a VoiceAgent instance for testing"""
        return VoiceAgent()
    
    @pytest.fixture
    def mock_room(self):
        """Create a mock room for testing"""
        room = Mock()
        room.name = "test-room"
        room.sid = "test-room-sid"
        return room
    
    @pytest.fixture
    def mock_participant(self):
        """Create a mock participant for testing"""
        participant = Mock()
        participant.identity = "test-user"
        participant.sid = "test-participant-sid"
        return participant
    
    def test_voice_agent_initialization(self, voice_agent):
        """Test VoiceAgent initialization"""
        assert voice_agent is not None
        assert hasattr(voice_agent, 'room')
        assert hasattr(voice_agent, 'participant')
    
    @pytest.mark.asyncio
    async def test_on_participant_connected(self, voice_agent, mock_room, mock_participant):
        """Test participant connection handling"""
        with patch.object(voice_agent, 'setup_audio_tracks') as mock_setup:
            await voice_agent.on_participant_connected(mock_participant, mock_room)
            mock_setup.assert_called_once_with(mock_participant)
    
    @pytest.mark.asyncio
    async def test_on_track_subscribed(self, voice_agent, mock_room, mock_participant):
        """Test track subscription handling"""
        mock_track = Mock()
        mock_track.kind = "audio"
        
        with patch.object(voice_agent, 'process_audio_track') as mock_process:
            await voice_agent.on_track_subscribed(mock_track, mock_participant, mock_room)
            mock_process.assert_called_once_with(mock_track)
    
    @pytest.mark.asyncio
    async def test_process_audio_track(self, voice_agent):
        """Test audio track processing"""
        mock_track = Mock()
        mock_track.kind = "audio"
        
        with patch.object(voice_agent, 'transcribe_audio') as mock_transcribe:
            mock_transcribe.return_value = "Hello, world!"
            await voice_agent.process_audio_track(mock_track)
            mock_transcribe.assert_called_once()
    
    @pytest.mark.asyncio
    async def test_generate_ai_response(self, voice_agent):
        """Test AI response generation"""
        user_message = "Hello, how are you?"
        
        with patch('openai.ChatCompletion.create') as mock_openai:
            mock_openai.return_value = {
                'choices': [{'message': {'content': 'I am doing well, thank you!'}}]
            }
            
            response = await voice_agent.generate_ai_response(user_message)
            assert response == "I am doing well, thank you!"
            mock_openai.assert_called_once()
    
    @pytest.mark.asyncio
    async def test_synthesize_speech(self, voice_agent):
        """Test speech synthesis"""
        text = "Hello, world!"
        
        with patch('openai.Audio.create') as mock_openai:
            mock_openai.return_value = b"fake_audio_data"
            
            audio_data = await voice_agent.synthesize_speech(text)
            assert audio_data == b"fake_audio_data"
            mock_openai.assert_called_once()

class TestAPIEndpoints:
    """Test cases for API endpoints"""
    
    @pytest.fixture
    def client(self):
        """Create a test client"""
        return TestClient(app)
    
    def test_health_endpoint(self, client):
        """Test health check endpoint"""
        response = client.get("/health")
        assert response.status_code == 200
        
        data = response.json()
        assert data["status"] == "healthy"
        assert "timestamp" in data
        assert "version" in data
    
    def test_connection_details_endpoint(self, client):
        """Test connection details endpoint"""
        with patch('server.get_livekit_token') as mock_token:
            mock_token.return_value = "fake_token"
            
            response = client.get("/api/connection-details")
            assert response.status_code == 200
            
            data = response.json()
            assert "url" in data
            assert "token" in data
            assert "room" in data
    
    def test_start_agent_endpoint(self, client):
        """Test start agent endpoint"""
        request_data = {
            "room_name": "test-room",
            "participant_name": "test-user",
            "ai_model": "gpt-4"
        }
        
        with patch('server.VoiceAgent') as mock_agent_class:
            mock_agent = Mock()
            mock_agent_class.return_value = mock_agent
            
            response = client.post("/api/agent/start", json=request_data)
            assert response.status_code == 200
            
            data = response.json()
            assert "session_id" in data
            assert "status" in data
            assert data["status"] == "active"
    
    def test_stop_agent_endpoint(self, client):
        """Test stop agent endpoint"""
        request_data = {"session_id": "test-session"}
        
        with patch('server.active_sessions') as mock_sessions:
            mock_sessions.get.return_value = Mock()
            
            response = client.post("/api/agent/stop", json=request_data)
            assert response.status_code == 200
            
            data = response.json()
            assert "session_id" in data
            assert "status" in data
            assert data["status"] == "terminated"
    
    def test_get_session_status_endpoint(self, client):
        """Test get session status endpoint"""
        session_id = "test-session"
        
        with patch('server.active_sessions') as mock_sessions:
            mock_session = Mock()
            mock_session.get_status.return_value = {
                "status": "active",
                "participants": [],
                "conversation_stats": {}
            }
            mock_sessions.get.return_value = mock_session
            
            response = client.get(f"/api/agent/status/{session_id}")
            assert response.status_code == 200
            
            data = response.json()
            assert "session_id" in data
            assert "status" in data
    
    def test_get_conversation_history_endpoint(self, client):
        """Test get conversation history endpoint"""
        session_id = "test-session"
        
        with patch('server.active_sessions') as mock_sessions:
            mock_session = Mock()
            mock_session.get_conversation_history.return_value = {
                "messages": [],
                "total_count": 0,
                "has_more": False
            }
            mock_sessions.get.return_value = mock_session
            
            response = client.get(f"/api/agent/history/{session_id}")
            assert response.status_code == 200
            
            data = response.json()
            assert "session_id" in data
            assert "messages" in data

class TestErrorHandling:
    """Test cases for error handling"""
    
    @pytest.fixture
    def client(self):
        """Create a test client"""
        return TestClient(app)
    
    def test_invalid_json_request(self, client):
        """Test handling of invalid JSON requests"""
        response = client.post(
            "/api/agent/start",
            data="invalid json",
            headers={"Content-Type": "application/json"}
        )
        assert response.status_code == 422
    
    def test_missing_required_fields(self, client):
        """Test handling of missing required fields"""
        request_data = {"room_name": "test-room"}  # Missing participant_name
        
        response = client.post("/api/agent/start", json=request_data)
        assert response.status_code == 422
    
    def test_nonexistent_session(self, client):
        """Test handling of nonexistent session"""
        with patch('server.active_sessions') as mock_sessions:
            mock_sessions.get.return_value = None
            
            response = client.get("/api/agent/status/nonexistent-session")
            assert response.status_code == 404
    
    def test_server_error_handling(self, client):
        """Test server error handling"""
        with patch('server.VoiceAgent') as mock_agent_class:
            mock_agent_class.side_effect = Exception("Test error")
            
            request_data = {
                "room_name": "test-room",
                "participant_name": "test-user"
            }
            
            response = client.post("/api/agent/start", json=request_data)
            assert response.status_code == 500

class TestIntegration:
    """Integration test cases"""
    
    @pytest.fixture
    def client(self):
        """Create a test client"""
        return TestClient(app)
    
    @pytest.mark.asyncio
    async def test_full_conversation_flow(self, client):
        """Test complete conversation flow"""
        # Start a session
        start_response = client.post("/api/agent/start", json={
            "room_name": "integration-test-room",
            "participant_name": "integration-test-user"
        })
        assert start_response.status_code == 200
        
        session_data = start_response.json()
        session_id = session_data["session_id"]
        
        # Check session status
        status_response = client.get(f"/api/agent/status/{session_id}")
        assert status_response.status_code == 200
        
        # Get conversation history
        history_response = client.get(f"/api/agent/history/{session_id}")
        assert history_response.status_code == 200
        
        # Stop the session
        stop_response = client.post("/api/agent/stop", json={
            "session_id": session_id
        })
        assert stop_response.status_code == 200

# Test configuration
@pytest.fixture(scope="session")
def event_loop():
    """Create an instance of the default event loop for the test session."""
    loop = asyncio.get_event_loop_policy().new_event_loop()
    yield loop
    loop.close()

# Run tests with: pytest tests/test_server.py -v
