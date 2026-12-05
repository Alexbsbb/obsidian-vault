----
type: automation-script
name: evolution-go-auto-fix
version: 1.0.0
description: Auto-diagnotico e reparador do Evolution Go
timeout: 300
notify_on_complete: true
notify_on_error: true
---

#!/bin/bash
# Evolution Go Auto-Fix Script

echo "🚀 Iniciando reparação automática do Evolution Go..."

# 1. Verificar se container existe
if ! docker ps -a | grep -q evolution_go; then
    echo "❌ Container não existe - Recriando..."
    docker run -d --name evolution_go \
        -p 8080:4000 \
        --restart unless-stopped \
        -e SERVER_PORT=4000 \
        -e GLOBAL_API_KEY=05f07a56faed2a8d31940fe98a81b398 \
        evoapicloud/evolution-go:0.7.2-beta
    echo "✅ Container criado"
else
    echo "✅ Container existe"
fi

# 2. Parar container atual
echo "🛑 Parando container..."
docker stop evolution_go

# 3. Verificar portas
echo "🔍 Verificando portas..."
docker port evolution_go

# 4. Recriar com configurações corretas
echo "🔧 Recriando container com portas corretas..."
docker rm evolution_go
docker run -d --name evolution_go \
    -p 8080:4000 \
    --restart unless-stopped \
    -e SERVER_PORT=4000 \
    -e GLOBAL_API_KEY=05f07a56faed2a8d31940fe98a81b398 \
    evoapicloud/evolution-go:0.7.2-beta

# 5. Aguardar inicialização
echo "⏳ Aguardando inicialização (10s)..."
sleep 10

# 6. Verificar se está rodando
docker ps | grep evolution_go

# 7. Testar endpoint
echo "🧪 Testando endpoint..."
curl -s http://localhost:4000/instance/all \
    -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398" \
    -w "\nStatus: %{http_code}\n"

# 8. Criar instância teste
echo "📱 Criando instância de teste..."
curl -X POST http://localhost:4000/instance/create \
    -H "Content-Type: application/json" \
    -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398" \
    -d '{"instanceName":"auto-test","integration":"WHATSAPP-BAILEYS","qrcode":true}'

echo "✅ Reparação concluída!"
echo "📡 Acesse: http://evogo.riquest.com.br"
echo "🔑 API Key: 05f07a...398"