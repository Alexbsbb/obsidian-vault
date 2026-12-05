---
type: skill
version: 2.0.0
creator: Hermes Forge
tags:
  - skills/troubleshooting
  - hermes-forge
  - evolution-go
---

# 🛠️ Skill: [[Evolution Go - SSH Troubleshooting]]

> **Descrição:** Diagnóstico automático do Evolution Go via SSH

## ⚡ Gatilhos de Ativação
- `ssh srv-riquest` - Conexão direta
- `evolution-go-diagnostic` - Script completo
- `evolution-go-fix` - Reparar automaticamente

## 🧠 Base de Conhecimento
- **Conceito Chave:** Evolution Go 0.7.2-beta roda em http://localhost:4000 dentro do container, exposto via Traefik em evogo.riquest.com.br
- **Porta interna:** 4000 | **Porta externa:** 8080
- **API Key:** 05f07a...398
- **Base URL pública:** https://evogo.riquest.com.br/

## 📋 Passos de Execução - APROACH DIRECTO

### 🔧 SCRIPT DE DIAGNÓSTICO (EXECUTE ISSO AGORA)

**No terminal local, cole e execute:**
```bash
ssh root@192.168.25.103 << 'EOF'
#!/bin/bash
echo "🔍 EVOLUTION GO - DIAGNÓSTICO AUTOMÁTICO"
echo "=========================================="

# 1. Container status
echo -e "\n1️⃣ Container:"
docker ps | grep evolution || { echo "❌ Parar tudo"; exit 1; }

# 2. Port mapping  
echo -e "\n2️⃣ Portas:"
docker port evolution_go 2>/dev/null

# 3. Health check
echo -e "\n3️⃣ Health:"
curl -s -o /dev/null -w "Status: %{http_code}\n" http://localhost:4000/instance/all -H "ApiKey: 05f07a...398" --max-time 5

# 4. Logs críticos
echo -e "\n4️⃣ Logs (últimos 5):"
docker logs evolution_go --tail 5 2>/dev/null | grep -i error || echo "✅ Sem erros críticos"

# 5. QR generation
echo -e "\n5️⃣ Teste instância:"
curl -s http://localhost:4000/instance/all -H "ApiKey: 05f07a...398" | grep -o '"instance":"[^"]*"' | head -1

echo -e "\n✅ Diagnóstico completo!"
EOF
```

### ⚡ COMANDO DE REPARAÇÃO RÁPIDA (se precisar)

**Se QR não aparece ou instância falha:**
```bash
ssh root@srv-riquest << 'EOF'
# Remover e recriar
curl -s -X POST http://localhost:4000/instance/delete -H "ApiKey: 05f07a...398" -d '{"instanceName":"alex-whatsapp"}' > /dev/null 2>&1
sleep 2

# Criar nova com QR
curl -X POST http://localhost:4000/instance/create \
  -H "Content-Type: application/json" \
  -H "ApiKey: 05f07a...398" \
  -d '{"instanceName":"alex-whatsapp","integration":"WHATSAPP-BAILEYS","qrcode":true,"delay":0}' && echo "✅ Instância criada!"

# Verificar
curl -s http://localhost:4000/instance/all -H "ApiKey: 05f07a...398" | grep alex-whatsapp
EOF
```

### 🔐 CONEXÃO SEM SENHA (CONFIGURAÇÃO ÚNICA)

**Execute uma vez no seu computador:**
```bash
ssh-keygen -t ed25519 -C "hermes@multi-server" -f ~/.ssh/id_ed25519 -N ""
ssh-copy-id -i ~/.ssh/id_ed25519.pub root@192.168.25.103
```

**Depois de configurado, é só:**
```bash
ssh root@srv-riquest "seu_comando"
```

### 📊 DIAGNÓSTICO INICIAL

**1. Verificar containers rodando:**
```bash
docker ps | grep evolution
```

**2. Ver logs do Evolution Go (últimos 100):**
```bash
docker logs --tail 100 evolution_go
```

**3. Verificar se porta 4000 está exposta:**
```bash
docker port evolution_go
# Deve mostrar: 0.0.0.0:8080->4000/tcp
```

### 🚀 RECRIAR INSTÂNCIA

**4. Parar container:**
```bash
docker stop evolution_go
```

**5. Verificar dados persistentes:**
```bash
docker volume ls | grep evolution
# backup database?
```

**6. Remover instância antiga (se existir):**
```bash
curl -X POST http://localhost:4000/instance/delete \
  -H "Content-Type: application/json" \
  -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398" \
  -d '{"instanceName": "alex-whatsapp"}'
```

**7. Criar nova instância:**
```bash
curl -X POST http://localhost:4000/instance/create \
  -H "Content-Type: application/json" \
  -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398" \
  -d '{
    "instanceName": "alex-whatsapp",
    "integration": "WHATSAPP-BAILEYS",
    "qrcode": true
  }'
```

**8. Verificar instância criada:**
```bash
curl -X GET http://localhost:4000/instance/all \
  -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398"
```

**9. Obter QR Code:**
```bash
curl -X GET "http://localhost:4000/instance/alex-whatsapp/qrcode" \
  -H "ApiKey: 05f07a56faed2a8d31940fe98a81b398"
```

### 🌐 TRAEFIK VERIFICATION

**10. Verificar configuração Traefik:**
```bash
docker inspect evolution_go | grep -i label
```

**11. Ver rotas Traefik:**
```bash
docker exec evolution_go cat /app/configs/*.json
```

### 🔄 REINICIAR SERVIÇO

**12. Reiniciar container:**
```bash
docker restart evolution_go
sleep 5
docker logs --tail 20 evolution_go
```

## 💬 Exemplos Práticos

* **Problema:** Container para
* **Solução:** `docker restart evolution_go`

* **Problema:** QR code não aparece após criar instância  
* **Solução:** Verificar se `qrcode: true` está no create

* **Problema:** Endpoints retornam 404
* **Solução:** Verificar port mapping com `docker port evolution_go`

---
_Note: Executar comandos um por vez e reportar resultados para diagnóstico_