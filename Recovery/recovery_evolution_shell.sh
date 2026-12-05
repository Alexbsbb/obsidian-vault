----
type: script
name: recovery_evolution_shell
description: Quick recovery script for Evolution Go containers
timeout: 60
notify_on_complete: true
----

#!/bin/bash
# Evolution Go Recovery Script
# Usage: ssh root@server 'curl -sSL https://recovery.script.url | bash'

echo "🔧 Evolution Go Recovery v1.0"

# Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    echo "❌ Docker not running"
    exit 1
fi

# Check existing containers
EXISTING=$(docker ps -a --format '{{.Names}}' | grep evolution)

if [ -n "$EXISTING" ]; then
    echo "🔄 Found container: $EXISTING"
    docker stop $EXISTING 2>/dev/null
    docker rm $EXISTING 2>/dev/null
fi

# Create new container
echo "📦 Creating fresh Evolution Go container..."
docker run -d \
  --name evolution_go \
  --restart unless-stopped \
  -p 8080:4000 \
  -e SERVER_PORT=4000 \
  -e GLOBAL_API_KEY=05f07a56faed2a8d31940fe98a81b398 \
  -v evolution_go_data:/app/dbdata \
  -v evolution_go_logs:/app/logs \
  evoapicloud/evolution-go:0.7.2-beta

echo "⏳ Waiting 15 seconds for startup..."
sleep 15

# Verify
echo "✅ Verification:"
docker ps | grep evolution
curl -s http://localhost:4000/instance/all -H "ApiKey: 05f07a..." | head -c 100

echo "🔗 Access at: http://evogo.riquest.com.br"