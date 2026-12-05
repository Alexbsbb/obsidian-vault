---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - hermes-forge
  - evolution-go
  - diagnostics
  - bug-troubleshooting
---

# 🛠️ Skill: [[evolution-go-diagnostics]]

> **Descrição:** Diagnóstico completo do Evolution Go via SSH com recuperação automática

## ⚡ Gatilhos de Ativação
- `npx freellmapi setup-hermes` - Reconectar instâncias
- `evolution-go-diagnostic` - Executar diagnóstico completo
- `evolution-go-reconnect {instance}` - Reconectar específica

## 🧠 Base de Conhecimento
- **Problema Comum 1:** Evolution Go v0.7.2 beta sem license válida
- **Problema Comum 2:** Container down ou porta 4000 bloqueada
- **Problema Comum 3:** Instância desconectada (QR expirado)
- **Alternativa:** Evolution API (gratuito, mais estável)

## 📋 DIAGNÓSTICO COMPLETO via SSH

```bash
#!/bin/bash
# evolution-go-diagnostics.sh

echo "🔍 DIAGNÓSTICO COMPLETO - Evolution Go"
echo "========================================"
echo ""

# 1. Health Check
echo "1️⃣ Health Check Container:"
if docker ps | grep -q evolution_go; then
    echo "   ✅ Container ATIVO"
    docker ps --format "  Status: {{.Status}}\n  Portas: {{.Ports}}" | grep evolution
else
    echo "   ❌ Container DESLIGADO"
    exit 1
fi

# 2. Verificar Porta 4000
echo -e "\n2️⃣ Porta 4000:"
if curl -s --max-time 5 http://localhost:4000/health >/dev/null 2>&1; then
    echo "   ✅ Porta 4000 responde"
else
    echo "   ❌ Porta 4000 BLOQUEADA"
    netstat -tlnp 2>/dev/null | grep :4000 || echo "   Nenhuma regra de porta encontrada"
fi

# 3. Check License
echo -e "\n3️⃣ Status License:"
LICENSE=$(docker exec evolution_go cat /app/db/.env 2>/dev/null | grep LICENSE || echo "")
if [ -n "$LICENSE" ]; then
    echo "   ✅ License encontrada: ${LICENSE:0:20}..."
else
    echo "   ❌ SEM LICENSE - Evolution Go limitado!"
fi

# 4. Instâncias conectadas
echo -e "\n4️⃣ Instâncias WhatsApp:"
docker exec evolution_go curl -s http://localhost:4000/instance/all \
  -H "ApiKey: 05f07a...398" | jq '.instance[]?.status' 2>/dev/null || echo "   Nenhuma instância encontrada"

# 5. Logs críticos
echo -e "\n5️⃣ Logs Recentes (últimos 5):"
docker logs --tail 5 evolution_go 2>/dev/null | grep -iE "(error|fail|warn)" || echo "   Sem erros críticos"

echo -e "\n📋 RESUMO:"
echo "Execute fix específico ou migre para Evolution API (gratuito)"
```

## 🔄 COMANDOS DE RECUPERAÇÃO ESPECÍFICOS

### **Fix 1: Container Down**
```bash
docker start evolution_go && sleep 15
curl -s http://localhost:4000/instance/all -H "ApiKey: ***"
```

### **Fix 2: Reiniciar + License**
```bash
docker rm -f evolution_go
docker run -d --name evolution_go -p 8080:4000 \
  -e SERVER_PORT=4000 \
  -e GLOBAL_API_KEY=05f07a...398 \
  -e LICENSE=$(cat /caminho/da/sua/license) \
  -v evolution_data:/app/dbdata \
  evoapicloud/evolution-go:v2.0.0
```

### **Fix 3: Reconectar Instância**
```bash
docker exec evolution_go \
  curl -X POST http://localhost:4000/instance/connect/ZapSender-Alex \
  -H "Content-Type: application/json" \
  -d '{"instance": "ZapSender-Alex"}'
```

## 🔀 MIGRAÇÃO PARA EVOLUTION API (Gratuito)

Se o Go estiver com problemas de license:

```bash
# 1. Parar Evolution Go
docker stop evolution_go

# 2. Rodar Evolution API (gratuito)
docker run -d --name evolution_api \
  -p 8080:8000 \
  -e PAIR_CODE=1234 \
  -v ./data:/var/lib/evolution \
  ghcr.io/shellhub-org/evolution-api:latest

# 3. Conectar com mesma chave
curl -X POST http://localhost:8080/instance/connect \
  -H "Content-Type: application/json" \
  -d '{"instance": "ZapSender-Alex"}'
```

## 📋 Referências

| Recurso | Link |
|---------|------|
| **Downgrade Imagem** | `evoapicloud/evolution-go:v2.0.0` |
| **Evolution API** | `ghcr.io/shellhub-org/evolution-api:latest` |
| **Documentação License** | https://docs.evolutionfoundation.com.br/ |
| **GitHub Issues** | https://github.com/Generation-Open/Evolution/issues |

---
_Note: Executar diagnóstico primeiro, depois aplicar fix específico!