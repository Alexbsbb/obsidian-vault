---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - skills/infrastructure
  - hermes-forge
---

# 🛠️ Skill: [[Multi-Server SSH Management]]

> **Descrição:** Gerenciamento organizado de múltiplos servidores via Obsidian

## ⚡ Gatilhos de Ativação
- `[[Servidores/CT200]]` - Server CT200 (192.168.2.216)
- `[[Servidores/Srv-Riquest]]` - Server Riquest (192.168.25.103)  
- `[[Servidores/{server}]]` - Pattern para novos servidores

## 🧠 Base de Conhecimento
- **Conceito Chave:** Cada servidor tem arquivo de configuração SSH separado
- **Padronização:** Todos usam SSH Key Authentication

## 📋 Estrutura no Obsidian

### 1. Criar pasta de referência:
```
Reference/
└── Servidores/
    ├── CT200.md
    ├── Srv-Riquest.md
    └── Templates/
        └── Servidor Template.md
```

### 2. Template de servido:
```markdown
---
server_name: CT200
ip: 192.168.2.216
tags:
  - servidor
  - CT200
---

# 🖥️ [[CT200 - Server Name]]

## 🔐 Configuração SSH
- **Host:** 192.168.2.216
- **User:** root
- **Type:** docker-node-manager

## 🐳 Serviços
- Docker Daemon
- Traefik
- Portainer

## 🔧 Scripts de Gerenciamento
### Reiniciar Docker
```bash
ssh root@192.168.2.216 "docker restart"
```

### Check Status
```bash
ssh root@192.168.2.216 "docker ps"
```
```

### 3. Comando genérico para qualquer servidor:
```bash
# Conectar em qualquer servidor
ssh root@<IP_SERVIDOR>

# Executar comando
ssh root@<IP> "<comando>"
```

## 💬 Exemplos Práticos

* **Adicionar novo servidor:** Criar novo arquivo em `Reference/Servidores/` usando template
* **Diagnóstico rápido:** `ssh -t root@<ip> "docker ps && docker logs --tail 50 <container>"`
* **Execução em massa:** Iterar arquivos de servidor para comandos automatizados

---
_Note: Use esta skill para gerenciar acesso a múltiplos servidores de forma centralizada