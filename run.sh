#!/bin/bash

./run_backend.sh &
PID_BACKEND=$!

./run_frontend.sh &
PID_FRONTEND=$!

./livekit.sh &
PID_LIVEKIT=$!

echo "Backend PID: $PID_BACKEND"
echo "Frontend PID: $PID_FRONTEND"
echo "LiveKit PID: $PID_LIVEKIT"