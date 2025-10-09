import os
import io
import wave
import logging
from typing import Optional, Any, AsyncIterable

from dotenv import load_dotenv
from openai import AsyncOpenAI

from livekit.agents import (
    Agent,
    AgentSession,
    JobContext,
    cli,
    WorkerOptions,
    RoomInputOptions
)
from livekit.agents.llm import LLM, ChatContext, ChatMessage, ChatRole
from livekit.agents.stt import STT, STTCapabilities, SpeechEvent, SpeechEventType, SpeechData
from livekit.agents.stt.stream_adapter import StreamAdapter
from livekit.agents.tts import TTS, ChunkedStream, TTSCapabilities, SynthesizedAudio
from livekit.agents.utils import AudioBuffer, merge_frames
from livekit import rtc

load_dotenv()
logging.basicConfig(level=logging.DEBUG)
logger = logging.getLogger("agent_openai_whisper")


# ---- STT class using OpenAI Whisper ----
class OpenAIWhisperSTT(STT):
    def __init__(self, api_key: str, *, streaming: bool = False):
        super().__init__(capabilities=STTCapabilities(streaming=streaming, interim_results=False))
        # Instantiate the AsyncOpenAI client
        self.client = AsyncOpenAI(api_key=api_key, base_url=os.getenv("WHISPER_API_URL"))

    async def _recognize_impl(
        self,
        buffer: AudioBuffer,
        *,
        language: Optional[str] = None,
        conn_options: Any = None,
        **kwargs
    ) -> SpeechEvent:
        # Merge frames and convert to WAV bytes
        buffer = merge_frames(buffer)
        buf = io.BytesIO()
        with wave.open(buf, "wb") as wf:
            wf.setnchannels(buffer.num_channels)
            wf.setsampwidth(2)  # 16 bits
            wf.setframerate(buffer.sample_rate)
            wf.writeframes(buffer.data)
        wav_bytes = buf.getvalue()

        try:
            # Call OpenAI transcription API
            resp = await self.client.audio.transcriptions.create(
                # model name — change to your supported one
                model="openai/whisper-large-v3-turbo",
                file=wav_bytes,
                temperature=0.0
            )
            logger.debug("Whisper STT response: %r", resp)
            # Extract text
            text = getattr(resp, "text", None)
            if text is None and isinstance(resp, dict):
                text = resp.get("text", "")
        except Exception as e:
            logger.error("STT error: %s", e, exc_info=True)
            return SpeechEvent(
                type=SpeechEventType.FINAL_TRANSCRIPT,
                alternatives=[SpeechData(text="", language=language or "")]
            )

        if not text:
            logger.warning("Whisper returned empty transcript")
        return SpeechEvent(
            type=SpeechEventType.FINAL_TRANSCRIPT,
            alternatives=[SpeechData(text=text or "", language=language or "")]
        )

# ---- TTS class using Parlor ----
class ParlorTTS(TTS):
    def __init__(
        self,
        parlor_url: str,
        *,
        description: Optional[str] = None,
        sample_rate: int = 24000,
        num_channels: int = 1
    ):
        from livekit.agents.tts import TTSCapabilities
        super().__init__(
            sample_rate=sample_rate,
            num_channels=num_channels,
            capabilities=TTSCapabilities(streaming=False),
        )
        self.parlor_url = parlor_url
        self.description = description or "A female speaker with a slightly low-pitched voice delivers her words quite expressively, in a very confined sounding environment with clear audio quality."
        import httpx
        self.client = httpx.AsyncClient(timeout=10.0)

    def synthesize(self, text: str, *, conn_options=None) -> ChunkedStream:
        logger.info("ParlorTTS.synthesize called with text: %r", text)
        
        class ParlorChunkedStream(ChunkedStream):
            async def _run(self, output_emitter):
                text = self._input_text
                logger.info("ParlorChunkedStream._run starting with text = %r", text)
                
                # Initialize the output emitter
                output_emitter.initialize(
                    request_id="parlor_tts_request",
                    sample_rate=self._tts.sample_rate,
                    num_channels=self._tts.num_channels,
                    mime_type="audio/wav",
                    stream=False
                )
                
                headers = {
                    "accept": "application/json",
                    "Content-Type": "application/json",
                    
                }
                body = {
                    "text": text,
                    "description": self._tts.description,
                     "language": "en",
                    "speaker": "Alison Dietlinde"
                }

                logger.info("ParlorChunkedStream calling Parlor API at %s", self._tts.parlor_url)
                try:
                    resp = await self._tts.client.post(self._tts.parlor_url, headers=headers, json=body)
                    logger.info("ParlorChunkedStream API response status: %s", resp.status_code)
                    logger.info("ParlorChunkedStream API response content-type: %s", resp.headers.get("content-type", "unknown"))
                    resp.raise_for_status()
                    
                    # Check if response is binary audio data (which it is based on the logs)
                    if resp.headers.get("content-type", "").startswith("audio/"):
                        audio_bytes = resp.content
                        logger.info("ParlorChunkedStream got binary audio content, %d bytes", len(audio_bytes))
                    else:
                        # Try to parse as JSON for other response formats
                        try:
                            resp_json = resp.json()
                            logger.info("ParlorChunkedStream API response received as JSON")
                            
                            # Check for audio in JSON response
                            audio_bytes = None
                            
                            # Try audio_base64 first
                            if "audio_base64" in resp_json:
                                import base64
                                audio_bytes = base64.b64decode(resp_json["audio_base64"])
                                logger.info("ParlorChunkedStream got audio_base64, decoded %d bytes", len(audio_bytes))
                            
                            # Try audio_bytes
                            elif "audio_bytes" in resp_json:
                                audio_bytes = resp_json["audio_bytes"]
                                logger.info("ParlorChunkedStream got audio_bytes, %d bytes", len(audio_bytes))
                            
                            # Try direct audio data
                            elif "audio" in resp_json:
                                audio_bytes = resp_json["audio"]
                                logger.info("ParlorChunkedStream got audio, %d bytes", len(audio_bytes))
                            
                            if audio_bytes is None:
                                logger.error("ParlorChunkedStream: no audio data found in JSON response")
                                logger.error("Response keys: %r", list(resp_json.keys()) if isinstance(resp_json, dict) else "Not a dict")
                                raise RuntimeError("ParlorTTS: no audio returned")
                                
                        except Exception as json_error:
                            logger.error("ParlorChunkedStream: failed to parse JSON response: %s", json_error)
                            raise RuntimeError("ParlorTTS: invalid response format")
                    
                    if audio_bytes is None:
                        logger.error("ParlorChunkedStream: no audio data found in response")
                        raise RuntimeError("ParlorTTS: no audio returned")

                    logger.info("ParlorChunkedStream pushing audio bytes to output_emitter")
                    output_emitter.push(audio_bytes)
                    logger.info("ParlorChunkedStream successfully pushed audio bytes")
                    
                    # For non-streaming audio (stream=False), we don't need to call end_segment()
                    # The audio is complete after pushing all bytes
                    logger.info("ParlorChunkedStream audio push completed")
                except Exception as e:
                    logger.error("ParlorChunkedStream error: %s", e, exc_info=True)
                finally:
                    logger.info("ParlorChunkedStream _run completed")
        
        stream = ParlorChunkedStream(tts=self, input_text=text, conn_options=conn_options)
        logger.info("ParlorTTS.synthesize returning ParlorChunkedStream")
        return stream

    async def _run(self, output_emitter, input_text=None):
        text = input_text or getattr(self, '_input_text', '')
        logger.info("TTS _run starting with text = %r", text)
        headers = {"Content-Type": "application/json"}
        body = {"text": text}
        if self.voice:
            body["voice"] = self.voice

        logger.info("TTS calling Parlor API at %s with body: %r", self.parlor_url, body)
        try:
            resp = await self.client.post(self.parlor_url, headers=headers, json=body)
            logger.info("TTS API response status: %s", resp.status_code)
            resp.raise_for_status()
            resp_json = resp.json()
            logger.info("TTS API response JSON keys: %r", list(resp_json.keys()))

            audio_b64 = resp_json.get("audio_base64")
            if audio_b64:
                import base64
                audio_bytes = base64.b64decode(audio_b64)
                logger.info("TTS got audio_base64, decoded %d bytes", len(audio_bytes))
            else:
                audio_bytes = resp_json.get("audio_bytes")
                if audio_bytes is None:
                    logger.error("TTS: no audio_base64 or audio_bytes in response")
                    raise RuntimeError("ParlorTTS: no audio returned")
                logger.info("TTS got audio_bytes, %d bytes", len(audio_bytes))

            frame = rtc.AudioFrame.from_bytes(
                audio_bytes, sample_rate=self.sample_rate, num_channels=self.num_channels
            )
            logger.info("TTS created AudioFrame: %d samples, %d channels, %d sample_rate", 
                       len(frame.data), frame.num_channels, frame.sample_rate)
            
            ev = SynthesizedAudio(
                frame=frame,
                request_id="",
                is_final=True,
                segment_id="",
                delta_text=text
            )
            logger.info("TTS sending synthesized audio event")
            output_emitter.push(ev)
            logger.info("TTS successfully sent audio event")
        except Exception as e:
            logger.error("TTS error: %s", e, exc_info=True)
        finally:
            logger.info("TTS _run completed")

# ---- OpenAI Compatible LLM ----
class OpenAICompatibleLLM(LLM):
    """OpenAI compatible LLM using custom endpoint"""
    
    def __init__(self, api_key: str, base_url: str, model: str = "microsoft/Phi-3.5-mini-instruct"):
        super().__init__()
        self.client = AsyncOpenAI(api_key=api_key, base_url=base_url)
        self._model_name = model
    
    def chat(
        self,
        *,
        chat_ctx: ChatContext,
        tools=None,
        conn_options=None,
        parallel_tool_calls=None,
        tool_choice=None,
        extra_kwargs=None,
    ):
        """Chat method that returns an LLMStream"""
        from livekit.agents.llm import LLMStream, ChatChunk, ChoiceDelta
        
        # Convert chat context to OpenAI format
        messages = []
        for item in chat_ctx.items:
            if hasattr(item, 'role') and hasattr(item, 'text_content'):
                messages.append({
                    "role": item.role,
                    "content": item.text_content
                })
        
        logger.info("OpenAICompatibleLLM processing %d messages", len(messages))
        
        class OpenAIStream(LLMStream):
            async def _run(self) -> None:
                try:
                    # Create completion using OpenAI client
                    completion = await self._llm.client.chat.completions.create(
                        model=self._llm._model_name,
                        messages=messages,
                        stream=True,
                        temperature=0.7,
                        max_tokens=1000
                    )
                    
                    # Stream the response
                    full_content = ""
                    chunk_id = 0
                    
                    async for chunk in completion:
                        if chunk.choices and len(chunk.choices) > 0:
                            delta = chunk.choices[0].delta
                            if hasattr(delta, 'content') and delta.content:
                                full_content += delta.content
                                chunk_id += 1
                                
                                # Send content chunk
                                content_chunk = ChatChunk(
                                    id=f"openai_chunk_{chunk_id}",
                                    delta=ChoiceDelta(content=delta.content)
                                )
                                await self._event_ch.send(content_chunk)
                    
                    logger.info("OpenAICompatibleLLM completed response: %s", full_content[:100] + "..." if len(full_content) > 100 else full_content)
                    
                    # Send completion chunk
                    completion_chunk = ChatChunk(
                        id=f"openai_completion_{chunk_id + 1}",
                        delta=ChoiceDelta()
                    )
                    await self._event_ch.send(completion_chunk)
                    
                except Exception as e:
                    logger.error("OpenAICompatibleLLM error: %s", e, exc_info=True)
                    # Send error response
                    error_chunk = ChatChunk(
                        id="openai_error",
                        delta=ChoiceDelta(content="I'm sorry, I encountered an error processing your request.")
                    )
                    await self._event_ch.send(error_chunk)
                    
                    # Send completion chunk
                    completion_chunk = ChatChunk(
                        id="openai_error_completion",
                        delta=ChoiceDelta()
                    )
                    await self._event_ch.send(completion_chunk)
        
        from livekit.agents.types import DEFAULT_API_CONNECT_OPTIONS
        
        return OpenAIStream(
            llm=self,
            chat_ctx=chat_ctx,
            tools=tools or [],
            conn_options=conn_options or DEFAULT_API_CONNECT_OPTIONS
        )

# ---- Entrypoint / setup ----
async def entrypoint(ctx: JobContext):
    openai_key = os.getenv("WHISPER_API_KEY")
    parlor_url = os.getenv("PARLOR_TTS_URL")
    
    # LLM credentials
    llm_token = "eyJhbGciOiJSUzI1NiIsInR5cCIgOiAiSldUIiwia2lkIiA6ICJGSjg2R2NGM2pUYk5MT2NvNE52WmtVQ0lVbWZZQ3FvcXRPUWVNZmJoTmxFIn0.eyJleHAiOjE3ODcwNTIxNDksImlhdCI6MTc1NTUxNjE0OSwianRpIjoiZjExNWFlNmYtZWYxNi00YmQ4LWFhMTEtZjg3YzY3NjUyNTU0IiwiaXNzIjoiaHR0cDovL2dhdGV3YXkuZTJlbmV0d29ya3MuY29tL2F1dGgvcmVhbG1zL2FwaW1hbiIsImF1ZCI6ImFjY291bnQiLCJzdWIiOiJjOWUzZTQ5OS04ZjQzLTQ1MDItYjY0My03NTRiZmM5YjhlMTkiLCJ0eXAiOiJCZWFyZXIiLCJhenAiOiJhcGltYW51aSIsInNlc3Npb25fc3RhdGUiOiI2MTRkYWU1Yy1lMjNiLTRmZjUtYWVmZS1kYjk3MzA5NzBmNjQiLCJhY3IiOiIxIiwiYWxsb3dlZC1vcmlnaW5zIjpbIiJdLCJyZWFsbV9hY2Nlc3MiOnsicm9sZXMiOlsib2ZmbGluZV9hY2Nlc3MiLCJ1bWFfYXV0aG9yaXphdGlvbiIsImFwaXVzZXIiLCJkZWZhdWx0LXJvbGVzLWFwaW1hbiJdfSwicmVzb3VyY2VfYWNjZXNzIjp7ImFjY291bnQiOnsicm9sZXMiOlsibWFuYWdlLWFjY291bnQiLCJtYW5hZ2UtYWNjb3VudC1saW5rcyIsInZpZXctcHJvZmlsZSJdfX0sInNjb3BlIjoicHJvZmlsZSBlbWFpbCIsInNpZCI6IjYxNGRhZTVjLWUyM2ItNGZmNS1hZWZlLWRiOTczMDk3MGY2NCIsImVtYWlsX3ZlcmlmaWVkIjpmYWxzZSwiaXNfcGFydG5lcl9yb2xlIjpmYWxzZSwibmFtZSI6Ik5hbWFuIE1vdWRnaWxsIiwicHJpbWFyeV9lbWFpbCI6Im5hbWFuLm1vdWRnaWxsQGUyZW5ldHdvcmtzLmNvbSIsImlzX3ByaW1hcnlfY29udGFjdCI6dHJ1ZSwicHJlZmVycmVkX3VzZXJuYW1lIjoibmFtYW4ubW91ZGdpbGxAZTJlbmV0d29ya3MuY29tIiwiZ2l2ZW5fbmFtZSI6Ik5hbWFuIiwiZmFtaWx5X25hbWUiOiJNb3VkZ2lsbCIsImVtYWlsIjoibmFtYW4ubW91ZGdpbGxAZTJlbmV0d29ya3MuY29tIiwiaXNfaW5kaWFhaV91c2VyIjpmYWxzZX0.OCuD0RF4wKiWx-4sjsyCqGPmQB-pZcJ_UpP41hIxrzl6u4LmKhsBan6WNiDRDkLYI5Y1cULLieqiepTv5b58jy83w6JloSZV4AtkSRYm8i6q32FEqqPiL47f5clMSJIFv9q0cp_UhjiDncJEoPzy8AQdOYrPUzM44lKWwnZ8UAE"
    llm_base_url = "https://infer.e2enetworks.net/project/p-6530/endpoint/is-6703/v1/"
    llm_model = "microsoft/Phi-3.5-mini-instruct"

    if not openai_key or not parlor_url:
        raise RuntimeError("Missing WHISPER_API_KEY or PARLOR_TTS_URL")

    # Setup STT
    base_stt = OpenAIWhisperSTT(openai_key, streaming=False)
    vad = None
    try:
        from livekit.plugins import silero
        vad = silero.VAD.load()
        stt = StreamAdapter(stt=base_stt, vad=vad)
        logger.info("VAD loaded successfully")
    except Exception as ex:
        logger.warning("Could not load VAD: %s", ex)
        stt = base_stt

    # Setup TTS
    tts = ParlorTTS(parlor_url, description="A female speaker with a slightly low-pitched voice delivers her words quite expressively, in a very confined sounding environment with clear audio quality.")

    # Setup LLM (OpenAI Compatible LLM)
    llm = OpenAICompatibleLLM(
        api_key=llm_token,
        base_url=llm_base_url,
        model=llm_model
    )

    # Create agent with proper components
    agent = Agent(
        instructions="You are a helpful AI assistant powered by Phi-3.5-mini-instruct. You can help users with various tasks and provide intelligent responses to their questions.",
        stt=stt,
        llm=llm,
        tts=tts,
        turn_detection="vad" if vad is not None else "stt",
        vad=vad
    )

    # Create session and start it
    session = AgentSession()
    await session.start(
        agent=agent,
        room=ctx.room,
    )

    # Connect to room
    await ctx.connect()
    
    logger.info("Agent connected and ready!")

if __name__ == "__main__":
    cli.run_app(WorkerOptions(entrypoint_fnc=entrypoint))