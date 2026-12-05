---
server_name: {{SERVER_NAME}}
ip: {{IP_ADDRESS}}
hostname: {{HOSTNAME}}
tags:
  - servidor
  - template
---

# 🖥️ [[{{SERVER_NAME}} - {{SERVER_NAME}}]]

## 📍 Informações de Conexão
- **IP:** {{IP_ADDRESS}}
- **Hostname:** {{HOSTNAME}}
- **User:** root
- **Port:** 22
- **Type:** {{SERVER_TYPE}}

## 🐳 Serviços Críticos
| Serviço | Container | Porta | Status |
|---------|-----------|-------|--------|
|  |  |  |  |

## 🔧 SSH Configuração (sem senha)

### ~/.ssh/config
```
Host {{HOSTNAME}}
    HostName {{IP_ADDRESS}}
    User root
    Port 22
    IdentityFile ~/.ssh/id_ed25519
```

### Teste de conexão
```bash
ssh {{HOSTNAME}} -o StrictHostKeyChecking=no
```

## 🛠️ Comandos Muito Usados

### Ver containers
```bash
ssh {{HOSTNAME}} "docker ps"
```

### Ver logs
```bash
ssh {{HOSTNAME}} "docker logs <container> --tail 50"
```

### Reiniciar serviço
```bash
ssh {{HOSTNAME}} "docker restart <container_name>"
```

## 🎯 Tarefas Pendentes
- [ ] 

## 📊 Últimos Logs (auto-update)
Verifique logs em: `docker_logs_<container>_<timestamp>.txt`

---
_Criado: {{DATE}} | Atualizado automaticamente via Hermes Forge_