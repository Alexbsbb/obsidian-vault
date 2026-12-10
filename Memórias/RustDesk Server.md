---
tags:
  - rustdesk
  - docker-swarm
  - traefik-central
  - infra
data: 2026-12-10
origem: Antigravity
---

# RustDesk Server + API Web (`srv-cidadeconectada`)

Stack Docker Swarm do servidor RustDesk self-hosted (`hbbs` + `hbbr`) com painel web e API open-source (`lejianwen/rustdesk-api`), hospedada em `srv-cidadeconectada` (`192.168.25.230`) atrás do Traefik Central (`170.83.214.246`).

## Arquitetura e Roteamento

- **Servidor Swarm:** `srv-cidadeconectada` (`192.168.25.230`)
- **Rede overlay:** `rede_cidade` (`external: true`)
- **Stack local:** `e:\Rustdesk\docker-stack.yml`
- **Domínios:**
  - `rustdesk.riquest.com.br` — ID Server (`hbbs`) via TCP/UDP bruto + Painel Web / API (`rustdesk_api`) via HTTPS
  - `rustdeskhbbr.riquest.com.br` — Relay Server (`hbbr`) via TCP bruto

### Fluxo de Tráfego

1. **TCP/UDP nativo do protocolo RustDesk** (Traefik Central em `mode: host` encaminhando para `192.168.25.230`):
   - `21115/tcp` → `rustdesk_hbbs` (teste NAT)
   - `21116/tcp` e `21116/udp` → `rustdesk_hbbs` (registro de ID, heartbeat e hole punching)
   - `21117/tcp` → `rustdesk_hbbr` (relay criptografado)
   - `21118/tcp` → `rustdesk_hbbs` (WebSocket hbbs / Web Client)
   - `21119/tcp` → `rustdesk_hbbr` (WebSocket hbbr / Web Client)
2. **HTTPS (`443/tcp`)** (Traefik Central → Traefik local na rede `rede_cidade` → `rustdesk_api:21114`):
   - Painel Admin em `https://rustdesk.riquest.com.br/_admin/`
   - API / Web Client em `https://rustdesk.riquest.com.br`
   - *Obs.:* `rustdeskhbbr.riquest.com.br` não deve estar em rotas HTTPS do Traefik Central (apenas TCP/UDP via serviço RustDesk).

## Volumes e Persistência

- `rustdesk_data` (`external: true`):
  - Montado em `/root` nos serviços `rustdesk_hbbs` e `rustdesk_hbbr`
  - Montado em modo somente leitura (`/rustdesk-server:ro`) no `rustdesk_api` para leitura automática de `/rustdesk-server/id_ed25519.pub` via `RUSTDESK_API_RUSTDESK_KEY_FILE`
- `rustdesk_api_data` (`external: true`):
  - Montado em `/app/data` no serviço `rustdesk_api` (banco SQLite de usuários, dispositivos, catálogo e configurações)
  - Criar antes do deploy no `srv-cidadeconectada`:
    ```bash
    docker volume create rustdesk_api_data
    ```

## Comandos Operacionais (`root@srv-cidadeconectada`)

### Ler chave pública (`id_ed25519.pub`)
A imagem `rustdesk/rustdesk-server:latest` é minimal (sem `cat` nem shell), portanto a leitura deve ser feita diretamente pelo ponto de montagem do volume no host:
```bash
cat "$(docker volume inspect rustdesk_data --format '{{.Mountpoint}}')/id_ed25519.pub"; echo
```

### Obter senha inicial do usuário `admin` do painel web
```bash
docker service logs $(docker service ls -q --filter name=rustdesk_api)
```
Acessar `https://rustdesk.riquest.com.br/_admin/` com usuário `admin` e alterar a senha no primeiro login.

### Configuração nos Clientes RustDesk
- **Servidor ID:** `rustdesk.riquest.com.br`
- **Servidor Relay:** `rustdeskhbbr.riquest.com.br`
- **Servidor API:** `https://rustdesk.riquest.com.br`
- **Key:** conteúdo completo de `id_ed25519.pub`

> Se clientes ficarem online (verde) mas travarem ao abrir a sessão remota atrás do Traefik Central, definir `ALWAYS_USE_RELAY=Y` no serviço `rustdesk_hbbs`.

## Deploy Automatizado via GPO (Windows / Active Directory)

- **Script PowerShell (Startup Script como `SYSTEM`):** `e:\Rustdesk\gpo\Deploy-RustDesk.ps1`
- **Guia de implantação AD/GPO:** `e:\Rustdesk\gpo\README-GPO.md`
- **Comportamento:** instala `.exe` (`--silent-install`) ou `.msi` (`/qn`), garante serviço `RustDesk`, aplica `rustdesk.riquest.com.br` / `rustdeskhbbr.riquest.com.br` / API / `Key` via `--config` e `C:\Windows\ServiceProfiles\LocalService\AppData\Roaming\RustDesk\config\RustDesk2.toml` (UTF-8 sem BOM), define senha permanente padrão (`--password`) com `verification-method = 'use-permanent-password'` e `approve-mode = 'password'`.
- **Segurança de compartilhamento:** usar compartilhamento oculto dedicado (ex.: `\\SERVIDOR\DeployRustDesk$`) com leitura restrita a **`Domain Computers`** + **`Domain Admins`** (removendo `Authenticated Users` / `Users` / `Everyone`) para evitar exposição da senha padrão contida no script.
- **Idempotência e logs:** salva hash SHA-256 em `C:\ProgramData\RustDesk-Deploy\config.hash` (só reaplica se a configuração/senha mudar) e registra execução + ID local em `C:\ProgramData\RustDesk-Deploy\deploy.log`.
