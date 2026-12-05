---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - skills/troubleshooting
  - hermes-forge
---

# 🛠️ Skill: [[Evolution Go - Auto Recovery]]

> **Descrição:** Recuperação automática do Evolution Go com diagnóstico de portas e containers

## ⚡ Gatilhos de Ativação
- Container não resposta: `http://localhost:4000`
- QR Code não gera: instância existe mas não conecta
- Error 404 em todos endpoints: container caiu

## 🧠 Base de Conhecimento
- **Conceito Chave:** Evolution Go precisa do container Docker ativo na porta 4000 interna e 8080 externa
- **Restrições:** Não funciona se Docker está parado ou porta 4000 já em uso

## 📋 Passos de Execução

### 1. Verificar estado atual
```bash
docker ps -a | grep evolution
docker port evolution_go
docker logs evolution_go --tail 10
```

### 2. Se container parado, reiniciar
```bash
docker start evolution_go
sleep 3
docker ps | grep evolution
```

### 3. Se não existe, criar novo
```bash
docker run -d --name evolution_go -p 8080:4000 evoapicloud/evolution-go:0.7.2-beta
```

### 4. Testar endpoint
```bash
curl -X POST http://localhost:4000/instance/connect/ZapSender-Alex \
  -H "ApiKey: 05f07a..." -H "Content-Type: application/json" \
  -d '{"instance":"ZapSender-Alex"}'
```

## 💬 Exemplos Práticos
* **Entrada:** Container parado, endpoints 404
* **Resposta:** `docker start evolution_go` + espera 3s + teste novo

---
_Note gerada pelo [[Hermes Forge]]._