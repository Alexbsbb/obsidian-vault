----
type: recovery-script
name: evolution-go-recovery
version: 1.0.0
description: Verificar e recuperar Evolution Go
timeout: 120
notify_on_complete: true
----

#!/bin/bash
echo "🔧 RECUPERAÇÃO Evolution Go - SRV-RIQUEST"
echo "============================================"

# 1. Verificar containers Docker
echo "1️⃣ Verificando containers..."
docker ps -a | grep evolution || echo "   ❌ Nenhum container Evolution encontrado"

# 2. Verificar se Docker está ativo
echo -e "\n2️⃣ Verificando Docker..."
if docker info >/dev/null 2>&1; then
    echo "   ✅ Docker ativo"
else
    echo "   ❌ Docker inativo"
    exit 1
fi

# 3. Verificar porta 4000
echo -e "\n3️⃣ Verificando porta 4000..."
netstat -tlnp 2>/dev/null | grep :4000 || echo "   ❌ Porta 4000 livre (container não ativo)"

# 4. Se container inativo, reiniciar
if ! docker ps | grep -q evolution_go; then
    echo -e "\n4️⃣ Container inativo - Recriando..."
    
    # Parar container antigo (se existir)
    docker rm -f evolution_go 2>/dev/null
    
    # Criar novo container
    docker run -d \
      --name evolution_go \
      --restart unless-stopped \
      -p 8080:4000 \
      -e SERVER_PORT=4000 \
      -e GLOBAL_API_KEY=05f07a56faed2a8d31940fe98a81b398 \
      -e POSTGRES_AUTH_DB="postgresql://postgres:ceaab78bac269316f947ac2c0112e06d@postgres:5432/evolution_go_auth?sslmode=disable" \
      -e POSTGRES_USERS_DB="postgresql://postgres:ceaab78bac269316f947ac2c0112e06d@postgres:5432/evolution_go_users?sslmode=disable" \
      -v evolution_go_data:/app/dbdata \
      -v evolution_go_logs:/app/logs \
      evoapicloud/evolution-go:0.7.2-beta
    
    echo "   Container criado!"
fi

# 5. Iniciar container
echo -e "\n5️⃣ Iniciando container..."
docker start evolution_go 2>/dev/null

# 6. Aguardar inicialização
echo -e "\n6️⃣ Aguardando inicialização (15 segundos)..."
sleep 15

# 7. Verificar saúde
echo -e "\n7️⃣ Verificando saúde..."
docker ps | grep evolution

# 8. Testar endpoint
echo -e "\n8️⃣ Testando endpoint..."
curl -s --max-time 10 http://localhost:4000/instance/all \
  -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398" \
  | head -c 300 || echo "   ❌ Endpoint ainda não responde"

echo -e "\n\n✅ Recuperação concluída!"