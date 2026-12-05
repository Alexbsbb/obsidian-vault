---
server_name: Srv-Riquest
ip: 192.168.25.103
hostname: srv-riquest
tags:
  - servidor
  - riquest
---

# 🖥️ [[Srv-Riquest - Evolution Go Server]]

## 📍 Informações de Conexão
- **IP:** 192.168.25.103
- **Hostname:** srv-riquest
- **User:** root
- **Port:** 22
- **Type:** Docker Swarm Manager

## 🐳 Serviços Críticos
| Serviço | Container | Porta | Status |
|---------|-----------|-------|--------|
| Evolution Go | evolution_go | 8080 | ⚠️ QR Code |
| Traefik | traefik | 443/80 | Online |
| PostgreSQL | postgres | 5432 | Online |

## 🔧 SSH Configuração (sem senha)

### ~/.ssh/config
```
Host srv-riquest
    HostName 192.168.25.103
    User root
    Port 22
    IdentityFile ~/.ssh/id_ed25519
```

### Teste de conexão
```bash
ssh srv-riquest -o StrictHostKeyChecking=no
```

## 🛠️ Comandos Muito Usados

### Ver containers
```bash
ssh srv-riquest "docker ps"
```

### Ver logs Evolution Go
```bash
ssh srv-riquest "docker logs evolution_go --tail 50"
```

### Reiniciar Evolution Go
```bash
ssh srv-riquest "docker restart evolution_go"
```

### Verificar portas
```bash
ssh srv-riquest "docker port evolution_go"
```

### Criar instância WhatsApp
```bash
ssh srv-riquest "curl -X POST http://localhost:4000/instance/create \\
  -H 'Content-Type: application/json' \\
  -H 'ApiKey: 05f07a...' \\
  -d '{\"instanceName\":\"alex-whatsapp\",\"integration\":\"WHATSAPP-BAILEYS\"}'"
```

## 🎯 Tarefas Pendentes
- [ ] Configurar SSH Key Authentication
- [ ] Verificar port mapping do Evolution Go
- [ ] Testar QR code generation

## 📊 Últimos Logs (auto-update)
Verifique logs em: `docker_logs_evolution_go_<timestamp>.txt`

---
_Criado: 2025 | Atualizado automaticamente via Hermes Forge_