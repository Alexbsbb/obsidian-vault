---
tags: [memoria, traefik, docker, swarm, web-panel, rustdesk]
data: 2026-12-10
origem: Antigravity
---

# Traefik Central Web Panel & RustDesk

## Produção e Repositório
- **URL de produção:** `https://paineltraefik.riquest.com.br`
- **Repositório:** `https://github.com/alexbuzatto/instaladortraefikcentral.git` (`E:\instaladortraefikcentral`)
- **Build sem GHCR/GitHub pago:** a Opção `12` (`Gerenciar Painel Web`) do `traefikcentral.sh` baixa o tarball público do branch `main`, faz o build local na máquina como `traefik-central-panel:local`, publica via `docker stack deploy --resolve-image never` e limpa automaticamente imagens/cache antigos (`limpar_imagens_antigas_painel`) após atingir `1/1`.

## RustDesk no Traefik Central
- Suporte ao roteamento TCP/UDP dedicado do RustDesk (`21115/tcp`, `21116/tcp`, `21116/udp` com `--entrypoints.rustdesk-21116-udp.udp.timeout=120s`, `21117/tcp`, opcional `21118-21119/tcp`) em `E:\instaladortraefikcentral\traefikcentral.sh` e no módulo **Serviços TCP/UDP** do painel web (`dynamic-config/rustdesk.yml` + `# BEGIN RUSTDESK ENTRYPOINTS/PORTS` em `mode: host`). O timeout UDP de `120s` substitui o padrão de `3s` do Traefik para cobrir o heartbeat de ~30s do `hbbs` e evitar quedas intermitentes de rendezvous; o gerador de Stack Swarm na UI também vem com `ALWAYS_USE_RELAY=Y` marcado por padrão para conexões em ~1s atrás do Traefik Central.
- Atualização de serviços TCP/UDP (`go2rtc` e `RustDesk`) no Swarm via `docker service inspect` + `docker service update` mantendo intactos os mounts e as portas `80`/`443`/`8080` originais do serviço `traefik-central_traefik-central`.
- **Teste ao vivo na tela Serviços TCP/UDP:** verifica conexões TCP (`21115`, `21116`, `21117`, `21118`, `21119`) e sonda real **UDP `21116`** enviando pacote protobuf `RegisterPeer` (`0x3a` esperado).
- **Gerador 1-clique:** salva domínio ID, Relay, API e Key em `{PANEL_DATA_DIR}/rustdesk_client.json` e gera a string de importação (`--config`).
- **Gerador GPO Windows (100% client-side):** na tela **Serviços TCP/UDP**, gera e baixa `Deploy-RustDesk.ps1` pré-preenchido com ID, Relay, API, Key e senha permanente padrão (processada apenas no navegador, nunca enviada ao backend) com proteção para `$` e aspas simples no PowerShell 5.1.
- **Downloads Oficiais RustDesk:** endpoint `GET /api/services/rustdesk/releases` (cache de 1h no backend consultando `releases/latest` do GitHub) exibe botões diretos na tela **Serviços TCP/UDP** para Windows 64-bit (`.exe`/`.msi`), Windows 32-bit `x86`, Windows ARM64, macOS (Apple Silicon/Intel), Linux (`.deb`/`.rpm`/`.AppImage`) e Android (`.apk`).
- **Separação visual Servidor vs Clientes & Stack Swarm:** a tela **Serviços TCP/UDP** separa explicitamente **Etapa 1 · Configuração no Servidor** (Traefik Central TCP/UDP + gerador de Stack Docker Swarm `hbbs`/`hbbr`/Painel PT-BR + Guia de Portas/Firewalls) e **Etapa 2 · Configuração nos Computadores Clientes** (App Cliente, Downloads e GPO Windows), além de auto-detectar domínios RustDesk já cadastrados em `servers.yml` quando `rustdesk_client.json` ainda não foi salvo.

## Painel Web Multiusuário (`E:\instaladortraefikcentral\web-panel\`)
- **Backend:** FastAPI + SQLite (`panel.db`, WAL + FK) + bcrypt + PyJWT (`tc_panel_token` HttpOnly) + Docker CLI + OpenSSL.
- **Compatibilidade 1:1:** lê e grava diretamente `/root/traefik-central/` (`docker-compose.yml`, `servers.yml`, `go2rtc.yml`, `rustdesk.yml`) com `config_lock` (`fcntl.flock`), backups `.bak.*` e rollback automático.
- **SSL & DNS:** combina leitura de `acme.json` (todos os resolvers e caminhos candidatos, identificando o container Traefik via label `com.docker.swarm.service.name=traefik-central_traefik-central`) com **sonda TLS paralela na porta `443`** para domínios atrás de proxy Cloudflare (ex.: Google Trust Services / WE1).
- **RBAC:** `super_admin` (Master) controla usuários, servidores, mutações de `go2rtc`/`RustDesk`, SSL/DNS, diagnóstico, logs e backups; `user` acessa apenas servidores liberados com permissões granulares (`can_view`, `can_add_domains`, `can_remove_domains`) e também acessa a tela **go2rtc & RustDesk** em modo visualização + testes de porta, downloads oficiais, configuração do app cliente, Stack Swarm e gerador de script GPO.
- **Frontend:** React + TypeScript + Tailwind CSS (paleta azul, tema claro e escuro).

## Relacionados
- [[Memórias/RustDesk Server|RustDesk Server + Painel Web + GPO]]
- [[00 - Início|Início — Cofre do Conhecimento]]
