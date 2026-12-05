---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - skills/troubleshooting
  - hermes-forge
---

# 🛠️ Skill: [[FreeLLMAPI - Verificação & Diagnostico]]

> **Descrição:** Procedimento para verificar se o FreeLLMAPI está funcionando e diagnosticar problemas de conexão.

## ⚡ Gatilhos de Ativação
- `http://localhost:3001/v1/models` - Verificar se API responde
- `docker compose logs freellmapi` - Ver logs do container
- `npx freellmapi keys list` - Verificar chaves configuradas

## 🧠 Base de Conhecimento
- **Conceito Chave:** FreeLLMAPI precisa de chaves API de provedores para funcionar; sem chaves, o endpoint responde mas não roteia
- **Restrições:** O router só funciona quando pelo menos um provedor tem chave válida e habilitada

## 📋 Passos de Execução

### 1. Verificar se o serviço está rodando
```bash
# Via curl
curl -s -o /dev/null -w '%{http_code}' http://localhost:3001/v1/models
# Esperado: 200 (OK)

# Via Docker
docker ps | grep freellmapi
```

### 2. Verificar os logs
```bash
docker compose logs -f freellmapi
# Ou no desktop app: tray → Open Logs Folder
```

### 3. Verificar chaves configuradas
```bash
npx freellmapi keys list
# Deve mostrar pelo menos uma chave habilitada
```

### 4. Testar um endpoint específico
```bash
curl -X POST http://localhost:3001/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer freellmapi-your-key" \
  -d '{
    "model": "auto:fast",
    "messages": [{"role": "user", "content": "Oi"}]
  }'
```

## 💬 Exemplos Práticos

* **Problema:** API não responde
* **Diagnóstico:** `docker compose logs freellmapi` mostra erro de porta ocupada
* **Solução:** `docker compose down` + `docker compose up -d`

* **Problema:** Modelos não aparecem
* **Diagnóstico:** Dashboard mostra "No keys configured"
* **Solução:** Adicionar chaves gratuitas nos provedores

---
_Note gerada automaticamente pelo [[Hermes Forge]]._