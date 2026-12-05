---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - skills/whatsapp
  - hermes-forge
  - evolution-go
---

# 🛠️ Skill: [[Evolution Go - QR Code Fix]]

> **Descrição:** Soluções para quando o QR Code não aparece ao criar instâncias do Evolution Go API

## ⚡ Gatilhos de Ativação
- `/instance/{name}/qrcode` - Endpoint para obter QR Code
- `curl -X POST http://seu-servidor/instance/create` - Criar nova instância

## 🧠 Base de Conhecimento
- **Conceito Chave:** O QR Code é gerado após a criação bem-sucedida da instância, mas pode falhar devido a permissões, portas ou configurações
- **Restrições:** Precisa do servidor rodando, porta correta, e sem conflitos de sessão

## 📋 Passos de Execução

### 1. Verificar Servidor Evolution Go
```bash
# Verificar se está rodando
docker ps | grep evolution
curl http://localhost:8080/instance/all
```

### 2. Criar Instância Corretamente
```bash
# Via API
curl -X POST http://localhost:8080/instance/create \
  -H "Content-Type: application/json" \
  -d '{
    "instanceName": "meu-whatsapp",
    "integration": "WHATSAPP-BAILEYS"
  }'
```

### 3. Obter QR Code (2 formas)
```bash
# Opção A: Via API com auth
curl -X GET http://localhost:8080/instance/meu-whatsapp/qrcode

# Opção B: Webhook direto
curl -X GET http://localhost:8080/instance/meu-whatsapp/qrcode \
  -H "apiKey: sua-api-key"
```

### 4. Se não aparecer, verifique:
- Logs do container: `docker logs evolution-go`
- Porta 8080 liberada
- Sem firewall bloqueando
- Instance criada com sucesso

## 💬 Exemplos Práticos

* **Problema:** QR code retorna 404
* **Diagnóstico:** Instância não criada ou nome errado
* **Solução:** Verificar `/instance/all` e usar nome correto

* **Problema:** QR code vazio
* **Diagnóstico:** Conexão instável ou proxy
* **Solução:** Verificar logs, tentar novamente em 10 segundos

---
_Note gerada automaticamente pelo [[Hermes Forge]]._