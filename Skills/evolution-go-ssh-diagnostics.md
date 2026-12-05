---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - skills/troubleshooting
  - hermes-forge
  - evolution-go
---

# 🛠️ Skill: [[Evolution Go - SSH Diagnostics]]

> **Descrição:** Comandos para diagnosticar e resolver problemas do Evolution Go via SSH no servidor

## ⚡ Gatilhos de Ativação
- SSH para srv-riquest
- Analisar containers Docker
- Verificar logs e portas

## 🧠 Base de Conhecimento
- **Conceito Chave:** Evolution Go roda em container Docker na porta 4000
- **Restrições:** Precisa de acesso root/sudo para diagnóstico completo

## 📋 Passos de Execução

### 1. Conectar via SSH
```bash
ssh usuario@srv-riquest
# ou
ssh root@srv-riquest
```

### 2. Verificar serviços rodando
```bash
# Ver containers Docker
docker ps | grep evolution

# Ver logs do Evolution Go
docker logs evolution_go

# Verificar status do container
docker inspect evolution_go
```

### 3. Verificar portas e conectividade
```bash
# Ver se porta 4000 está liberada
netstat -tulpn | grep 4000

# Testar conexão local
curl -X GET http://localhost:4000/instance/all -H "ApiKey: 05f07a..."

# Verificar se Traefik está configurado
docker network ls | grep riquest
```

### 4. Recriar instância se necessário
```bash
# Parar container (se preciso)
docker stop evolution_go

# Remover instância antiga (se existir)
docker exec evolution_go evolution-cli delete-instance nome-instancia

# Reiniciar container
docker restart evolution_go
```

## 💬 Exemplos Práticos

* **Problema:** QR code não aparece
* **Diagnostico SSH:** Ver logs do container → verificar porta 4000
* **Solucao:** Reiniciar container ou verificar configuração Traefik

* **Problema:** Instância não criada
* **Diagnostico SSH:** `docker logs evolution_go | grep "instance"`
* **Solucao:** Verificar permissões do banco de dados

---
_Note gerada automaticamente pelo [[Hermes Forge]]._