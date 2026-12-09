---
tags: [memoria, traefik, docker, swarm, web-panel, rustdesk]
data: 2026-12-09
origem: Antigravity
---

# Traefik Central Web Panel & RustDesk

## RustDesk no Traefik Central
- Adicionado suporte ao roteamento TCP/UDP dedicado do RustDesk (`21115/tcp`, `21116/tcp`, `21116/udp`, `21117/tcp`, opcional `21118-21119/tcp`) em `E:\instaladortraefikcentral\traefikcentral.sh` (`dynamic-config/rustdesk.yml` + `# BEGIN RUSTDESK ENTRYPOINTS/PORTS` em `mode: host`), seguindo o padrão do `go2rtc`.
- Stack Swarm do RustDesk corrigida em `E:\Rustdesk\docker-stack.yml` (sem labels HTTP do Traefik, portas `mode: host`, `hbbs -r rustdeskhbbr.riquest.com.br:21117 -k _` e `hbbr -k _`).

## Painel Web Multiusuário (`E:\instaladortraefikcentral\web-panel\`)
- **Backend:** FastAPI + SQLite (`panel.db`, WAL + FK) + bcrypt + PyJWT (`tc_panel_token` HttpOnly) + Docker CLI + OpenSSL.
- **Compatibilidade 1:1:** lê e grava diretamente `/root/traefik-central/` (`docker-compose.yml`, `servers.yml`, `go2rtc.yml`, `rustdesk.yml`) com `config_lock` (`fcntl.flock`), backups `.bak.*` e rollback automático.
- **RBAC:** `super_admin` (Master) controla usuários, servidores, `go2rtc`, `RustDesk`, SSL/DNS, diagnóstico, logs e backups; `user` acessa apenas servidores liberados com permissões granulares (`can_view`, `can_add_domains`, `can_remove_domains`).
- **Frontend:** React + TypeScript + Tailwind CSS (paleta azul, tema claro e escuro com toggle).
- **Imagem Docker:** `ghcr.io/alexbuzatto/traefik-central-panel:v1.0.0` (build multi-stage validado localmente).
- **Instalador:** Opção `12` (`Gerenciar Painel Web`) e pergunta opcional ao final da Opção `1` em `E:\instaladortraefikcentral\traefikcentral.sh`.
