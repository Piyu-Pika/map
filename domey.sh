#!/bin/bash
PORT=8080
BASE_URL="http://localhost:$PORT/auth"

# Start server in background
echo "Starting server..."
go run cmd/auth/main.go > server.log 2>&1 &
SERVER_PID=$!
echo "Server PID: $SERVER_PID"

# Wait for server to start
sleep 10

# Register
echo "Testing Register..."
REGISTER_RESPONSE=$(curl -s -X POST $BASE_URL/register \
  -H "Content-Type: application/json" \
  -d '{"email": "test@example.com", "password": "password123"}')

echo "Register Response: $REGISTER_RESPONSE"

# Login
echo "Testing Login..."
LOGIN_RESPONSE=$(curl -s -X POST $BASE_URL/login \
  -H "Content-Type: application/json" \
  -d '{"email": "test@example.com", "password": "password123"}')

echo "Login Response: $LOGIN_RESPONSE"

TOKEN=$(echo $LOGIN_RESPONSE | jq -r .token)

if [ "$TOKEN" != "null" ] && [ -n "$TOKEN" ]; then
  echo "✅ Authentication successful! Token received."
else
  echo "❌ Authentication failed!"
  echo "Server Log:"
  cat server.log
  kill $SERVER_PID
  exit 1
fi

# Cleanup
echo "Stopping server..."
kill $SERVER_PID
