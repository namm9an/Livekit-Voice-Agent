#!/bin/bash
source .venv/bin/activate

export LIVEKIT_API_SECRET=secret
export LIVEKIT_API_KEY=devkey

python3 server.py dev


