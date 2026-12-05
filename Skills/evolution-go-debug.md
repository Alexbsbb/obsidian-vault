---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - hermes-forge
  - bug-troubleshooting
  - evolution-go
---

# 🛠️ Skill: [[evolution-go-debug]]

> **Descrição:** Diagnóstico rápido e correção de bugs no Evolution Go

## ⚡ Gatilhos de Ativação
- `npx freellmapi setup-hermes` - Configurar via CLI
- `docker logs evolution_go` - Ver logs do container
- `curl http://localhost:4000` - Testar health endpoint

## 🧠 Base de Conhecimento
- **Conceito Chave:** Evolution Go v0.7.2 beta precisa de PostgreSQL + Redis e liberação de portas 8080/4000
- **Restrições:** Não usar loop infinito - timeouts em 15s, máximo 3 tentativas

## 📋 Diagnóstico RÁPIDO (30s)

```bash
# 1. Health Check
curl -s --max-time 10 \
  http://localhost:4000/instance/all \
  -H "ApiKey: 05f07a...398" \
  | jq '.instance.status' 2>/dev/null || echo "FALHA: Container offline"

# 2. Status Container
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" \
  | grep evolution || echo "NENHUM CONTAINER EVOLUTION"

# 3. Logs Recentes (últimos 10)
docker logs --tail 10 evolution_go 2>/dev/null \
  | head -c 500 || echo "SEM LOGS"
```

## 🔍 Identificar PROBLEMA ESPECÍFICO

| Sintoma | Causa Provável | Fix Imediato |
|---------|----------------|--------------|
| `/instance/all` retorna `{}` | DB não inicializado | `$(docker exec evolution_go npx prisma migrate dev --create-only)` |
| Porta ocupada | Outro serviço na 8080 | `docker stop <outro_container>` |
| QR não aparece | Instância desconectada | `curl -X DELETE .../disconnect` |
| Mensagem não vem | Webhook não configurado | `curl -X PUT /settings/{id} -d '{"webhook": "http:..."}'` |

## 💬 Exemplo Prático de FIX

**Problema:** "Conexão recusada na porta 4000"

```bash
# Passo 1: Matar processo na porta 4000
fuser -k 4000/tcp 2>/dev/null

# Passo 2: Reiniciar container
docker restart evolution_go

# Passo 3: Testar novamente
curl --max-time 15 http://localhost:4000/health || echo "Aguarde 30s e tente novamente"
```

---
_Note: Executar comando por vez, não em lote!