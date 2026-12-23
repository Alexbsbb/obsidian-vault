---
tags:
  - rustdesk
  - docker-swarm
  - traefik-central
  - gpo
  - active-directory
  - infra
data: 2026-12-10
origem: Antigravity
---

# RustDesk Server + Painel Web + Deploy GPO (Runbook Completo)

Runbook autocontido com toda a arquitetura, portas, regras de firewall/MikroTik, stack Docker Swarm, comandos de operação, solução de problemas e automação de clientes Windows via GPO para o ambiente **Riquest / Cidade Conectada**.

---

## 1. Visão Geral e Arquitetura

- **Servidor Swarm da aplicação:** `srv-cidadeconectada` (`192.168.25.230`)
- **Rede overlay:** `rede_cidade` (`external: true`)
- **Gateway / Proxy de borda:** Traefik Central (`170.83.214.246`) — Painel Web em `https://paineltraefik.riquest.com.br`
- **Domínios:**
  - `rustdesk.riquest.com.br` → ID Server (`hbbs`) via TCP/UDP bruto + Painel Web / API (`rustdesk_api`) via HTTPS
  - `rustdeskhbbr.riquest.com.br` → Relay Server (`hbbr`) via TCP bruto
- **DNS:** ambos os domínios apontam para `170.83.214.246` (**proxy Cloudflare DESLIGADO / DNS Only**, pois Cloudflare não encaminha portas 21115–21119 nem tráfego UDP).
- **Pasta local no workstation:** `e:\Rustdesk\`

### Fluxo de Tráfego
1. **Protocolo nativo RustDesk (TCP/UDP bruto):** Cliente → `170.83.214.246` → MikroTik DST-NAT → Traefik Central (`mode: host`, `dynamic-config/rustdesk.yml`) → `192.168.25.230` (`rustdesk_hbbs` / `rustdesk_hbbr` em `mode: host`).
2. **Painel Web, API & Web Client WSS (`21114`, `21118`, `21119` por trás de HTTPS):** Cliente / Navegador → `https://rustdesk.riquest.com.br` (`443`) → Traefik Central → Traefik local de `srv-cidadeconectada` (`https://192.168.25.230:443`) → `rustdesk_api:21114` (rotas `/` e `/_admin/`) e WebSockets `wss://.../ws/id` → `rustdesk_hbbs:21118` e `wss://.../ws/relay` → `rustdesk_hbbr:21119` na rede `rede_cidade`. *(Sem essas labels `PathPrefix(/ws/id)` e `PathPrefix(/ws/relay)` com `priority=20` em `hbbs`/`hbbr`, o Web Client V2 bate em 404 na API.)*

---

## 2. Portas, Firewall, MikroTik e Traefik Central

### Tabela de Portas

| Porta | Protocolo | Serviço / Destino | Função | Obrigatória |
|---|---|---|---|---|
| `21115` | TCP | `hbbs` (`rustdesk_hbbs`) | Teste de tipo de NAT entre clientes | Sim |
| `21116` | TCP | `hbbs` (`rustdesk_hbbs`) | TCP Hole Punching e estabelecimento de sessão | Sim |
| `21116` | UDP | `hbbs` (`rustdesk_hbbs`) | Registro de ID e Heartbeat (sem UDP fica **"Não pronto"**) | **Crítica** |
| `21117` | TCP | `hbbr` (`rustdesk_hbbr`) | Tráfego criptografado via Relay quando P2P direto falha | Sim |
| `21118` | TCP | `hbbs` (`rustdesk_hbbs`) | WebSocket do Web Client | Opcional |
| `21119` | TCP | `hbbr` (`rustdesk_hbbr`) | Relay WebSocket do Web Client | Opcional |
| `443` | TCP | `rustdesk_api:21114` | Painel Admin (`/_admin/`), API e Web Client via Traefik HTTPS | Sim (com API) |

### Comandos MikroTik RouterOS (NAT de borda → Traefik Central)

```routeros
# Substitua <IP_TRAEFIK_CENTRAL> pelo IP interno do servidor onde o Traefik Central roda
# Opcional: adicione in-interface=<INTERFACE_WAN> para restringir apenas a entrada WAN
/ip firewall nat
add chain=dstnat protocol=tcp dst-port=21115 action=dst-nat to-addresses=<IP_TRAEFIK_CENTRAL> to-ports=21115 comment="RustDesk hbbs NAT test"
add chain=dstnat protocol=tcp dst-port=21116 action=dst-nat to-addresses=<IP_TRAEFIK_CENTRAL> to-ports=21116 comment="RustDesk hbbs TCP"
add chain=dstnat protocol=udp dst-port=21116 action=dst-nat to-addresses=<IP_TRAEFIK_CENTRAL> to-ports=21116 comment="RustDesk hbbs UDP (critica)"
add chain=dstnat protocol=tcp dst-port=21117 action=dst-nat to-addresses=<IP_TRAEFIK_CENTRAL> to-ports=21117 comment="RustDesk hbbr Relay"
add chain=dstnat protocol=tcp dst-port=21118 action=dst-nat to-addresses=<IP_TRAEFIK_CENTRAL> to-ports=21118 comment="RustDesk Web hbbs"
add chain=dstnat protocol=tcp dst-port=21119 action=dst-nat to-addresses=<IP_TRAEFIK_CENTRAL> to-ports=21119 comment="RustDesk Web hbbr"
```

### Configuração no Traefik Central (`https://paineltraefik.riquest.com.br`)
- **Servidores → `cidadeconectada`:**
  - **Manter** `rustdesk.riquest.com.br` nas rotas HTTPS (atende o Painel Web / API `rustdesk_api:21114`).
  - **Remover** `rustdeskhbbr.riquest.com.br` das rotas HTTPS (não fala HTTP).
- **Serviços TCP/UDP → RustDesk:**
  - **Ativo**, IP destino `192.168.25.230`, com portas Web Client (`21118`/`21119`) habilitadas.
  - Entrypoint UDP `21116` configurado com **`--entrypoints.rustdesk-21116-udp.udp.timeout=120s`** (o padrão de `3s` do Traefik expirava o mapeamento NAT antes do heartbeat de ~30s do `hbbs`, causando erros intermitentes de `"Falha ao conectar ao servidor de rendezvous"`).

---

## 3. Stack Docker Swarm Completa (Portainer)

### Pré-requisito em `root@srv-cidadeconectada` (`192.168.25.230`)
Criar o volume persistente do painel/API antes do primeiro deploy:
```bash
docker volume create rustdesk_api_data
```
*(O volume `rustdesk_data` e a rede `rede_cidade` já existem.)*

### Deploy / Atualização no Portainer
A imagem traduzida 100% para Português (`pt-BR`) está publicada no GHCR como **`ghcr.io/alexbuzatto/rustdesk-api-ptbr:v1.0.0`** (e `:latest`). Certifique-se de que o pacote está como **Public** no GitHub (`https://github.com/users/alexbuzatto/packages/container/rustdesk-api-ptbr/settings`).

Cole **todo** o YAML abaixo em **Stacks → editar stack → Editor**, marque **Re-pull image** e clique em **Update the stack**:

```yaml
version: "3.8"

services:

## --------------------------- HBBS --------------------------- ##

  rustdesk_hbbs:
    image: rustdesk/rustdesk-server:latest
    command: hbbs -r rustdeskhbbr.riquest.com.br:21117 -k _

    volumes:
      - rustdesk_data:/root

    networks:
      - rede_cidade

    ports:
      - target: 21115
        published: 21115
        protocol: tcp
        mode: host
      - target: 21116
        published: 21116
        protocol: tcp
        mode: host
      - target: 21116
        published: 21116
        protocol: udp
        mode: host
      - target: 21118
        published: 21118
        protocol: tcp
        mode: host

    environment:
      - TZ=America/Sao_Paulo
      - ALWAYS_USE_RELAY=Y
      - RUST_LOG=info

    deploy:
      mode: replicated
      replicas: 1
      placement:
        constraints:
          - node.role == manager
      resources:
        limits:
          cpus: "0.5"
          memory: 256M
      labels:
        - traefik.enable=true
        - traefik.http.routers.rustdesk_ws_id.rule=Host(`rustdesk.riquest.com.br`) && PathPrefix(`/ws/id`)
        - traefik.http.routers.rustdesk_ws_id.entrypoints=websecure
        - traefik.http.routers.rustdesk_ws_id.priority=20
        - traefik.http.routers.rustdesk_ws_id.tls.certresolver=letsencryptresolver
        - traefik.http.routers.rustdesk_ws_id.tls=true
        - traefik.http.routers.rustdesk_ws_id.service=rustdesk_ws_id
        - traefik.http.services.rustdesk_ws_id.loadbalancer.server.port=21118
        - traefik.http.services.rustdesk_ws_id.loadbalancer.passHostHeader=true

## --------------------------- HBBR --------------------------- ##

  rustdesk_hbbr:
    image: rustdesk/rustdesk-server:latest
    command: hbbr -k _

    volumes:
      - rustdesk_data:/root

    networks:
      - rede_cidade

    ports:
      - target: 21117
        published: 21117
        protocol: tcp
        mode: host
      - target: 21119
        published: 21119
        protocol: tcp
        mode: host

    environment:
      - TZ=America/Sao_Paulo
      - LIMIT_SPEED=200
      - SINGLE_BANDWIDTH=50
      - TOTAL_BANDWIDTH=500
      - RUST_LOG=info

    deploy:
      mode: replicated
      replicas: 1
      placement:
        constraints:
          - node.role == manager
      resources:
        limits:
          cpus: "1"
          memory: 512M
      labels:
        - traefik.enable=true
        - traefik.http.routers.rustdesk_ws_relay.rule=Host(`rustdesk.riquest.com.br`) && PathPrefix(`/ws/relay`)
        - traefik.http.routers.rustdesk_ws_relay.entrypoints=websecure
        - traefik.http.routers.rustdesk_ws_relay.priority=20
        - traefik.http.routers.rustdesk_ws_relay.tls.certresolver=letsencryptresolver
        - traefik.http.routers.rustdesk_ws_relay.tls=true
        - traefik.http.routers.rustdesk_ws_relay.service=rustdesk_ws_relay
        - traefik.http.services.rustdesk_ws_relay.loadbalancer.server.port=21119
        - traefik.http.services.rustdesk_ws_relay.loadbalancer.passHostHeader=true

## --------------------------- API --------------------------- ##

  rustdesk_api:
    image: ghcr.io/alexbuzatto/rustdesk-api-ptbr:v1.0.0

    volumes:
      - rustdesk_api_data:/app/data
      - rustdesk_data:/rustdesk-server:ro

    networks:
      - rede_cidade

    environment:
      - TZ=America/Sao_Paulo
      - RUSTDESK_API_LANG=pt-BR
      - RUSTDESK_API_ADMIN_TITLE=RustDesk Riquest
      - RUSTDESK_API_APP_WEB_CLIENT=1
      - RUSTDESK_API_RUSTDESK_ID_SERVER=rustdesk.riquest.com.br:21116
      - RUSTDESK_API_RUSTDESK_RELAY_SERVER=rustdeskhbbr.riquest.com.br:21117
      - RUSTDESK_API_RUSTDESK_API_SERVER=https://rustdesk.riquest.com.br
      - RUSTDESK_API_RUSTDESK_KEY_FILE=/rustdesk-server/id_ed25519.pub

    deploy:
      mode: replicated
      replicas: 1
      placement:
        constraints:
          - node.role == manager
      resources:
        limits:
          cpus: "0.5"
          memory: 512M
      labels:
        - traefik.enable=true
        - traefik.http.routers.rustdesk_api.rule=Host(`rustdesk.riquest.com.br`)
        - traefik.http.routers.rustdesk_api.entrypoints=websecure
        - traefik.http.routers.rustdesk_api.priority=10
        - traefik.http.routers.rustdesk_api.tls.certresolver=letsencryptresolver
        - traefik.http.routers.rustdesk_api.tls=true
        - traefik.http.routers.rustdesk_api.service=rustdesk_api
        - traefik.http.services.rustdesk_api.loadbalancer.server.port=21114
        - traefik.http.services.rustdesk_api.loadbalancer.passHostHeader=true

## --------------------------- VOLUMES --------------------------- ##

volumes:
  rustdesk_data:
    external: true
    name: rustdesk_data
  rustdesk_api_data:
    external: true
    name: rustdesk_api_data

## --------------------------- NETWORKS --------------------------- ##

networks:
  rede_cidade:
    external: true
    name: rede_cidade
```

---

## 4. Comandos Operacionais e Troubleshooting (`root@srv-cidadeconectada`)

### Ler a chave pública (`id_ed25519.pub`)
A imagem `rustdesk/rustdesk-server:latest` é minimalista (não possui `cat` nem `sh` dentro do container). Leia diretamente pelo ponto de montagem do volume no host:
```bash
cat "$(docker volume inspect rustdesk_data --format '{{.Mountpoint}}')/id_ed25519.pub"; echo
```
*(Se `hbbs` ou `hbbr` acusarem chave corrompida por causa da `KEY=` hexadecimal antiga, apague os arquivos `id_ed25519*` da pasta exibida pelo `docker volume inspect` e reinicie ambos os serviços para gerar um par novo.)*

### Ler a senha inicial do usuário `admin` do painel web
```bash
docker service logs $(docker service ls -q --filter name=rustdesk_api)
```
Acesse **`https://rustdesk.riquest.com.br/_admin/`**, entre com usuário **`admin`** e a senha exibida nos logs, e altere-a no primeiro login.

### Configuração manual nos clientes (ou no Painel Traefik Central)
- **Servidor ID:** `rustdesk.riquest.com.br`
- **Servidor Relay:** `rustdeskhbbr.riquest.com.br`
- **Servidor API:** `https://rustdesk.riquest.com.br`
- **Key:** conteúdo completo de `id_ed25519.pub`

> **Dica de performance atrás do Traefik Central:** `ALWAYS_USE_RELAY=Y` vem ativo por padrão na stack para evitar espera de ~9s tentando P2P entre VLANs/proxy reverso (abre sessões em ~1s via `hbbr`), combinado com `--entrypoints.rustdesk-21116-udp.udp.timeout=120s` no Traefik Central (padrão era `3s` contra heartbeat de ~30s do RustDesk) para eliminar timeouts intermitentes de rendezvous.

---

## 5. Automação de Clientes Windows via GPO (Active Directory)

### Passo a passo da implantação
1. **Baixar o instalador oficial MSI 64-bit** em <https://github.com/rustdesk/rustdesk/releases/latest> (`rustdesk-x.x.x-x86_64.msi`) e colocar na pasta compartilhada (`.msi` é nativo via `msiexec.exe /qn /norestart` e garante conclusão síncrona como `SYSTEM`).
2. **Criar compartilhamento oculto seguro** (ex.: `C:\DeployRustDesk` compartilhado como **`DeployRustDesk$`**):
   - **CRÍTICO:** **não** colocar no `SYSVOL` / `NETLOGON`, pois qualquer usuário comum (`Authenticated Users` / `Usuários autenticados`) tem permissão de leitura e poderia abrir o `.ps1` para ver a senha fixa.
   - **Compartilhamento (Sharing Permissions):** remover `Everyone`/`Todos`; manter apenas **`Computadores do domínio`** (`Domain Computers` → **Ler**) e **`Admins. do domínio`** (`Domain Admins` → **Controle total**).
   - **NTFS (Security):** desabilitar herança, remover `Usuários` / `Usuários autenticados` / `Todos`; manter apenas **`SISTEMA`** (Controle total), **`Admins. do domínio`** (Controle total) e **`Computadores do domínio`** (Leitura e execução).
   - **Desbloquear arquivos baixados da internet:** rodar no servidor `Unblock-File -Path "C:\DeployRustDesk\*"` (arquivos baixados via navegador trazem *Mark-of-the-Web* que bloqueia execução silenciosa no boot).
3. **Editar as linhas no topo do `Deploy-RustDesk.ps1` (ou `RustDesk.ps1`):**
   - `$InstallerPath` (`\\SEU-SERVIDOR\DeployRustDesk$\rustdesk-1.5.5-x86_64.msi`)
   - `$PublicKey` (obtida em `id_ed25519.pub`)
   - `$PermanentPassword` (senha fixa padrão das máquinas)
4. **Configurar a GPO no `gpmc.msc`:**
   - Vincular à **OU dos computadores** desejados (no domínio `INTRANET`, atenção se as estações estão em `CN=Computers` — `CN=Computers` não recebe GPO vinculada; mova-as para uma OU gerenciada ou vincule no domínio/OU correta e valide com `gpresult /r /scope computer`).
   - `Configuração do Computador` → `Políticas` → `Configurações do Windows` → `Scripts (Inicialização/Encerramento)` → `Inicialização` → aba **Scripts do PowerShell** → adicionar `\\SEU-SERVIDOR\DeployRustDesk$\RustDesk.ps1` (selecionar *Executar primeiro scripts do Windows PowerShell*).
   - **(Obrigatório para Windows 10/11 com SSD e Inicialização Rápida)** `Configuração do Computador` → `Políticas` → `Modelos Administrativos` → `Sistema` → `Logon` → habilitar **`Sempre aguardar a rede na inicialização do computador e no logon`**, e em `Modelos Administrativos` → `Sistema` → `Desligamento` → **`Exigir uso da inicialização rápida`** → **`Desabilitado`** *(senão o "Desligar" hiberna o kernel e pula o script no dia seguinte)*. Para notebooks no **Wi-Fi**, alternativa recomendada: criar uma **Tarefa Agendada via GPO** rodando como `NT AUTHORITY\SYSTEM` com atraso de 1 minuto após inicialização.
5. **Comportamento obrigatório no RustDesk 1.5+ e compatibilidade v3:**
   - No RustDesk 1.5+, `--config`, `--option` e `--password` comunicam via **IPC** com o serviço Windows `RustDesk` ativo (`src/core_main.rs` + `src/ipc.rs` + `trusted_devices::config::update_auth`). Editar `RustDesk2.toml` em disco com o serviço rodando é sobrescrito ou rejeitado sem sincronizar autenticação.
   - O script **v3** (`hashPayload` com prefixo `v3|`) é compatível com **PowerShell 2.0+ (Windows 7) até 5.1 (Windows 10/11)** (sem `[PSCustomObject]`/`IsNullOrWhiteSpace`), detecta `Program Files` e `Program Files (x86)`, suporta fallback `rustdesk-x86.exe` / `$InstallerPath32` para 32-bit, atualiza RustDesk antigo (`< 1.4.0`), aguarda até **45s** pelo compartilhamento UNC, copia o instalador para **cache local** (`C:\ProgramData\RustDesk-Deploy\cache\`) antes de rodar o `msiexec` (evita erro SMB `1619`/`1603`), usa `| Out-String` no `Invoke-RustDeskCli` (captura síncrona de executável GUI no PS 5.1), valida `Done!` no `--password` com retry antes de gravar `config.hash`, reinicia o serviço e registra a leitura final no log.
6. **Testar e auditar:**
   - Teste manual como Administrador: `powershell.exe -ExecutionPolicy Bypass -File "\\SEU-SERVIDOR\DeployRustDesk$\RustDesk.ps1"`
   - Logs locais em cada estação (incluindo ID, servidor, modo e retorno `--password`): `C:\ProgramData\RustDesk-Deploy\deploy.log`
   - Para **rotacionar a senha padrão** no futuro, altere `$PermanentPassword` no script; o hash SHA-256 salvo em `C:\ProgramData\RustDesk-Deploy\config.hash` muda e todas as máquinas atualizam no próximo boot.

### Código completo de `Deploy-RustDesk.ps1` (`e:\Rustdesk\gpo\Deploy-RustDesk.ps1`)

```powershell
<#
.SYNOPSIS
    Instalacao e configuracao automatizada do RustDesk via GPO (Startup Script - v3).
.DESCRIPTION
    Executa como SYSTEM na inicializacao do computador (Windows 7/8/10/11, 32/64-bit):
    1. Compativel com PowerShell 2.0+ (Win 7) ate PowerShell 5.1 (Win 10/11).
    2. Detecta instalacao em Program Files e Program Files (x86) e atualiza RustDesk < 1.4.0.
    3. Aguarda ate 45s pela rede/compartilhamento UNC (util em Wi-Fi/boot rapido).
    4. Copia o instalador (.msi ou .exe) para cache local antes de executar (evita erro SMB 1619/1603).
    5. Garante o servico Windows 'RustDesk' ativo e com IPC pronto.
    6. Aplica servidor ID, Relay, API, Key e opcoes via IPC ('--config' e '--option').
    7. Define a senha permanente via IPC ('--password') exigindo confirmacao 'Done!'.
    8. Reinicia o servico, valida leitura final e grava log em C:\ProgramData\RustDesk-Deploy\deploy.log.
#>

$ErrorActionPreference = 'Stop'

# ==============================================================================
# CONFIGURACAO (EDITE OS CAMPOS NECESSARIOS ANTES DE PUBLICAR NA GPO)
# ==============================================================================
$InstallerPath      = '\\SEU-SERVIDOR\DeployRustDesk$\rustdesk.msi'  # Instalador principal 64-bit (.msi ou .exe)
$InstallerPath32    = ''                                              # Opcional: caminho para rustdesk-x86.exe (Win 7 / 32-bit)
$IdServer           = 'rustdesk.riquest.com.br'
$RelayServer        = 'rustdeskhbbr.riquest.com.br'
$ApiServer          = 'https://rustdesk.riquest.com.br'
$PublicKey          = 'COLE_AQUI_A_CHAVE_ID_ED25519_PUB'
$PermanentPassword  = 'COLE_AQUI_A_SENHA_PADRAO_FORTE'

# Metodos de verificacao e aprovacao:
#   $VerificationMethod: "use-permanent-password" | "use-both-passwords" | "use-temporary-password"
#   $ApproveMode:        "password" | "password-click" | "click"
$VerificationMethod = 'use-permanent-password'
$ApproveMode        = 'password'

# Altere para $true apenas se quiser forcar reaplicacao ignorando o hash salvo
$ForceReapply       = $false

# ==============================================================================
# CAMINHOS INTERNOS
# ==============================================================================
$ConfigDir   = "C:\Windows\ServiceProfiles\LocalService\AppData\Roaming\RustDesk\config"
$TomlPath    = Join-Path $ConfigDir "RustDesk2.toml"
$StateDir    = "C:\ProgramData\RustDesk-Deploy"
$CacheDir    = Join-Path $StateDir "cache"
$LogFile     = Join-Path $StateDir "deploy.log"
$HashFile    = Join-Path $StateDir "config.hash"
$Utf8NoBom   = New-Object System.Text.UTF8Encoding($false)
$MinVersion  = New-Object System.Version("1.4.0")
$RustDeskExe = $null

# ==============================================================================
# FUNCOES AUXILIARES (COMPATIVEIS COM POWERSHELL 2.0+)
# ==============================================================================
function Test-EmptyString {
    param([string]$Value)
    return ([string]::IsNullOrEmpty($Value) -or ($Value.Trim().Length -eq 0))
}

function Ensure-Directory {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -ItemType Directory -Force | Out-Null
    }
}

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("INFO", "WARN", "ERROR")]
        [string]$Level = "INFO"
    )
    Ensure-Directory -Path $StateDir
    $timestamp = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    $line = "[$timestamp] [$Level] [$env:COMPUTERNAME] $Message"
    try {
        [System.IO.File]::AppendAllText($LogFile, ($line + [Environment]::NewLine), $Utf8NoBom)
    } catch {
        # Evita falha fatal se o arquivo de log estiver bloqueado momentaneamente
    }
    Write-Output $line
}

function Get-StringSha256 {
    param([string]$InputText)
    $sha = $null
    try {
        $sha = [System.Security.Cryptography.SHA256]::Create()
    } catch {
        $sha = New-Object System.Security.Cryptography.SHA256CryptoServiceProvider
    }
    try {
        $bytes = $Utf8NoBom.GetBytes($InputText)
        $hashBytes = $sha.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hashBytes)).Replace("-", "").ToLowerInvariant()
    } finally {
        if ($null -ne $sha) { $sha.Dispose() }
    }
}

function Escape-JsonString {
    param([string]$Value)
    if ($null -eq $Value) { return "" }
    $escaped = $Value.Replace("\", "\\").Replace('"', '\"')
    $escaped = $escaped.Replace("`r", "\r").Replace("`n", "\n").Replace("`t", "\t")
    return $escaped
}

function New-RustDeskConfigString {
    param(
        [string]$HostServer,
        [string]$Relay,
        [string]$Api,
        [string]$Key
    )
    $parts = New-Object System.Collections.Generic.List[string]
    [void]$parts.Add('"host":"' + (Escape-JsonString $HostServer) + '"')
    [void]$parts.Add('"relay":"' + (Escape-JsonString $Relay) + '"')
    if (-not (Test-EmptyString $Api)) {
        [void]$parts.Add('"api":"' + (Escape-JsonString $Api) + '"')
    }
    [void]$parts.Add('"key":"' + (Escape-JsonString $Key) + '"')
    $json = '{' + ([string]::Join(',', $parts.ToArray())) + '}'
    $bytes = $Utf8NoBom.GetBytes($json)
    $b64 = [Convert]::ToBase64String($bytes).TrimEnd('=')
    $chars = $b64.ToCharArray()
    [Array]::Reverse($chars)
    return (-join $chars)
}

function Find-RustDeskExe {
    $candidates = @(
        "C:\Program Files\RustDesk\rustdesk.exe",
        "C:\Program Files (x86)\RustDesk\rustdesk.exe"
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }
    return $null
}

function Get-InstalledRustDeskVersion {
    param([string]$ExePath)
    if ((Test-EmptyString $ExePath) -or (-not (Test-Path -LiteralPath $ExePath))) {
        return $null
    }
    try {
        $fvi = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($ExePath)
        $rawVer = $fvi.FileVersion
        if (Test-EmptyString $rawVer) {
            $rawVer = $fvi.ProductVersion
        }
        if (-not (Test-EmptyString $rawVer)) {
            $clean = ($rawVer -replace '[^0-9\.].*$', '').Trim('.')
            $parts = $clean.Split('.')
            if ($parts.Length -ge 2) {
                while ($parts.Length -lt 3) {
                    $parts += "0"
                }
                $verStr = [string]::Join('.', $parts[0..2])
                return (New-Object System.Version($verStr))
            }
        }
    } catch {
        # Ignora erro de parse de versao e mantem $null
    }
    return $null
}

function Wait-ForFile {
    param(
        [string]$FilePath,
        [int]$TimeoutSeconds = 60
    )
    $elapsed = 0
    while ($elapsed -lt $TimeoutSeconds) {
        try {
            if (Test-Path -LiteralPath $FilePath) {
                return $true
            }
        } catch {
            # Compartilhamento ainda inicializando
        }
        Start-Sleep -Seconds 2
        $elapsed += 2
    }
    try {
        return (Test-Path -LiteralPath $FilePath)
    } catch {
        return $false
    }
}

function Get-RustDeskService {
    $svc = Get-Service -Name "RustDesk" -ErrorAction SilentlyContinue
    if ($null -eq $svc) {
        $svc = Get-Service -Name "rustdesk" -ErrorAction SilentlyContinue
    }
    return $svc
}

function Invoke-RustDeskCli {
    param([string[]]$CliArgs)
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $outText = (& $RustDeskExe @CliArgs 2>&1 | Out-String)
        $exitCode = $LASTEXITCODE
        $trimmed = ""
        if ($null -ne $outText) { $trimmed = $outText.Trim() }
        return (New-Object PSObject -Property @{
            ExitCode = $exitCode
            Output   = $trimmed
        })
    } finally {
        $ErrorActionPreference = $prevPref
    }
}

function Wait-ForRustDeskIpc {
    param([int]$TimeoutSeconds = 30)
    $elapsed = 0
    while ($elapsed -lt $TimeoutSeconds) {
        $res = Invoke-RustDeskCli -CliArgs @("--get-id")
        $idLine = ($res.Output -split '\r?\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^[A-Za-z0-9_-]{4,}$' } | Select-Object -Last 1)
        if (($res.ExitCode -eq 0) -and (-not (Test-EmptyString $idLine))) {
            return $idLine
        }
        Start-Sleep -Seconds 2
        $elapsed += 2
    }
    return $null
}

# ==============================================================================
# FLUXO PRINCIPAL
# ==============================================================================
try {
    Ensure-Directory -Path $StateDir
    $osVersion = [System.Environment]::OSVersion.Version
    $is64BitOs = ([IntPtr]::Size -eq 8) -or (-not (Test-EmptyString $env:ProgramW6432))
    $archLabel = if ($is64BitOs) { "64-bit" } else { "32-bit" }
    $isLegacyOs = ($osVersion.Major -lt 10)
    $psVer = $PSVersionTable.PSVersion.ToString()
    Write-Log "Iniciando deploy RustDesk v3 (OS: $osVersion | Arch: $archLabel | PS: $psVer)..."

    if ((Test-EmptyString $PublicKey) -or ($PublicKey -like "*COLE_AQUI*")) {
        Write-Log "PublicKey nao configurada no script. Abortando." "ERROR"
        exit 1
    }
    if ((Test-EmptyString $PermanentPassword) -or ($PermanentPassword -like "*COLE_AQUI*")) {
        Write-Log "PermanentPassword nao configurada no script. Abortando." "ERROR"
        exit 1
    }

    $hashInstaller = $InstallerPath
    if (((-not $is64BitOs) -or $isLegacyOs) -and (-not (Test-EmptyString $InstallerPath32))) {
        $hashInstaller = $InstallerPath32
    }
    $installerLeaf = [System.IO.Path]::GetFileName($hashInstaller)
    $hashPayload = "v3|$IdServer|$RelayServer|$ApiServer|$PublicKey|$PermanentPassword|$VerificationMethod|$ApproveMode|$installerLeaf"
    $desiredHash = Get-StringSha256 -InputText $hashPayload

    $RustDeskExe = Find-RustDeskExe
    $installedVer = Get-InstalledRustDeskVersion -ExePath $RustDeskExe
    $needInstall = ($null -eq $RustDeskExe)
    if ((-not $needInstall) -and ($null -ne $installedVer) -and ($installedVer -lt $MinVersion)) {
        Write-Log "Versao antiga detectada ($installedVer < $MinVersion). Sera atualizada." "WARN"
        $needInstall = $true
    }

    $currentSvc = Get-RustDeskService
    $savedHash = ""
    if (Test-Path -LiteralPath $HashFile) {
        $savedHash = ([System.IO.File]::ReadAllText($HashFile, $Utf8NoBom)).Trim()
    }

    if ((-not $ForceReapply) -and
        (-not $needInstall) -and
        ($null -ne $currentSvc) -and
        ($currentSvc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running) -and
        (Test-Path -LiteralPath $TomlPath) -and
        ($savedHash -eq $desiredHash)) {
        Write-Log "RustDesk ja instalado ($installedVer), servico ativo e configuracao v3 atualizada (hash OK)."
        exit 0
    }

    # 1. Instalacao / atualizacao silenciosa usando cache local (evita falha SMB)
    if ($needInstall) {
        $effectiveInstaller = $InstallerPath
        $shareDir = [System.IO.Path]::GetDirectoryName($InstallerPath)
        if (-not (Test-EmptyString $shareDir)) {
            Write-Log "Aguardando acesso ao compartilhamento '$shareDir' (ate 45s)..."
            $null = Wait-ForFile -FilePath $shareDir -TimeoutSeconds 45
        }

        if ((-not $is64BitOs) -or $isLegacyOs) {
            if (-not (Test-EmptyString $InstallerPath32)) {
                $effectiveInstaller = $InstallerPath32
                Write-Log "Windows $osVersion ($archLabel) detectado. Usando instalador 32-bit/legado: '$effectiveInstaller'."
            } elseif (-not (Test-EmptyString $shareDir)) {
                $fallbackX86 = Join-Path $shareDir "rustdesk-x86.exe"
                if (Test-Path -LiteralPath $fallbackX86) {
                    $effectiveInstaller = $fallbackX86
                    Write-Log "Windows $osVersion ($archLabel) detectado. Usando fallback '$effectiveInstaller'."
                }
            }
        }

        $effLeaf = [System.IO.Path]::GetFileName($effectiveInstaller)
        if ((-not $is64BitOs) -and ($effLeaf -match '\.msi$|x86_64|x64')) {
            Write-Log "SO 32-bit detectado, mas '$effectiveInstaller' parece ser 64-bit/MSI. Defina `$InstallerPath32 ou coloque 'rustdesk-x86.exe' na pasta." "ERROR"
            exit 6
        }

        Write-Log "Validando instalador '$effectiveInstaller'..."
        if (-not (Wait-ForFile -FilePath $effectiveInstaller -TimeoutSeconds 45)) {
            Write-Log "Instalador inacessivel em '$effectiveInstaller'. Verifique rede, compartilhamento e permissoes." "ERROR"
            exit 2
        }

        Ensure-Directory -Path $CacheDir
        $localCache = Join-Path $CacheDir $effLeaf
        try {
            Write-Log "Copiando instalador para cache local '$localCache'..."
            Copy-Item -LiteralPath $effectiveInstaller -Destination $localCache -Force

            $ext = ([System.IO.Path]::GetExtension($localCache)).ToLowerInvariant()
            if ($ext -eq ".msi") {
                Write-Log "Executando instalacao silenciosa MSI (cache local)..."
                $proc = Start-Process -FilePath "msiexec.exe" -ArgumentList "/i `"$localCache`" /qn /norestart" -Wait -PassThru -NoNewWindow
                Write-Log "msiexec finalizado com codigo $($proc.ExitCode)."
            } else {
                Write-Log "Executando instalacao silenciosa EXE (--silent-install)..."
                $proc = Start-Process -FilePath $localCache -ArgumentList "--silent-install" -Wait -PassThru -NoNewWindow
                Write-Log "Instalador EXE finalizado com codigo $($proc.ExitCode)."
            }
        } finally {
            if (Test-Path -LiteralPath $localCache) {
                Remove-Item -LiteralPath $localCache -Force -ErrorAction SilentlyContinue
            }
        }

        $waitElapsed = 0
        $RustDeskExe = Find-RustDeskExe
        while (($null -eq $RustDeskExe) -and ($waitElapsed -lt 60)) {
            Start-Sleep -Seconds 2
            $waitElapsed += 2
            $RustDeskExe = Find-RustDeskExe
        }
        if ($null -eq $RustDeskExe) {
            Write-Log "Timeout aguardando executavel do RustDesk apos instalacao." "ERROR"
            exit 3
        }
        Write-Log "Executavel encontrado em '$RustDeskExe'."
    }

    # 2. Garantir servico Windows registrado, em execucao e com IPC disponivel
    $currentSvc = Get-RustDeskService
    if ($null -eq $currentSvc) {
        Write-Log "Servico RustDesk ausente. Registrando via --install-service..."
        Start-Process -FilePath $RustDeskExe -ArgumentList "--install-service" -Wait -NoNewWindow
        $waitSec = 0
        while (($null -eq $currentSvc) -and ($waitSec -lt 15)) {
            Start-Sleep -Seconds 2
            $waitSec += 2
            $currentSvc = Get-RustDeskService
        }
    }
    if ($null -eq $currentSvc) {
        Write-Log "Servico RustDesk nao foi registrado. Abortando." "ERROR"
        exit 4
    }
    if ($currentSvc.Status -ne [System.ServiceProcess.ServiceControllerStatus]::Running) {
        Write-Log "Iniciando servico '$($currentSvc.Name)'..."
        Start-Service -Name $currentSvc.Name
        $currentSvc.WaitForStatus([System.ServiceProcess.ServiceControllerStatus]::Running, (New-TimeSpan -Seconds 20))
    }

    $ipcId = Wait-ForRustDeskIpc -TimeoutSeconds 30
    if (Test-EmptyString $ipcId) {
        Write-Log "Timeout aguardando IPC do servico RustDesk responder ao --get-id." "ERROR"
        exit 4
    }
    Write-Log "Servico ativo e IPC pronto (ID atual: $ipcId)."

    # 3. Aplicar configuracao do servidor via IPC (--config + --option)
    $configString = New-RustDeskConfigString -HostServer $IdServer -Relay $RelayServer -Api $ApiServer -Key $PublicKey
    Write-Log "Aplicando servidor ID, Relay, API e Key via IPC..."
    $null = Invoke-RustDeskCli -CliArgs @("--config", $configString)
    $null = Invoke-RustDeskCli -CliArgs @("--option", "custom-rendezvous-server", $IdServer)
    $null = Invoke-RustDeskCli -CliArgs @("--option", "relay-server", $RelayServer)
    if (-not (Test-EmptyString $ApiServer)) {
        $null = Invoke-RustDeskCli -CliArgs @("--option", "api-server", $ApiServer)
    }
    $null = Invoke-RustDeskCli -CliArgs @("--option", "key", $PublicKey)

    # 4. Aplicar opcoes de seguranca via IPC (sem editar RustDesk2.toml manualmente)
    Write-Log "Aplicando verification-method='$VerificationMethod' e approve-mode='$ApproveMode' via IPC..."
    $vRes = Invoke-RustDeskCli -CliArgs @("--option", "verification-method", $VerificationMethod)
    if ($vRes.Output) { Write-Log "Retorno verification-method: $($vRes.Output)" }
    $aRes = Invoke-RustDeskCli -CliArgs @("--option", "approve-mode", $ApproveMode)
    if ($aRes.Output) { Write-Log "Retorno approve-mode: $($aRes.Output)" }

    # 5. Definir senha permanente padrao via IPC com retry e validacao 'Done!'
    $pwdArg = $PermanentPassword.Replace('"', '\"')
    $pwdOk = $false
    $lastPwdOut = ""
    for ($attempt = 1; $attempt -le 5; $attempt++) {
        Write-Log "Aplicando senha permanente via --password (tentativa $attempt/5)..."
        $pwdRes = Invoke-RustDeskCli -CliArgs @("--password", $pwdArg)
        $lastPwdOut = $pwdRes.Output
        if ($lastPwdOut) {
            Write-Log "Retorno --password: $lastPwdOut"
        }
        if ($lastPwdOut -match 'Done!') {
            $pwdOk = $true
            break
        }
        if ($attempt -lt 5) {
            Start-Sleep -Seconds 2
        }
    }
    if (-not $pwdOk) {
        Write-Log "Falha ao definir senha permanente (retorno: '$lastPwdOut'). Hash nao salvo." "ERROR"
        exit 5
    }

    # 6. Reiniciar servico e validar leitura final via IPC
    $currentSvc = Get-RustDeskService
    if ($null -ne $currentSvc) {
        Write-Log "Reiniciando servico '$($currentSvc.Name)' para efetivar configuracao..."
        Restart-Service -Name $currentSvc.Name -Force
        $currentSvc.WaitForStatus([System.ServiceProcess.ServiceControllerStatus]::Running, (New-TimeSpan -Seconds 20))
    }

    $postId = Wait-ForRustDeskIpc -TimeoutSeconds 20
    $rustdeskId = if ($postId) { $postId } else { $ipcId }
    $readHost    = (Invoke-RustDeskCli -CliArgs @("--option", "custom-rendezvous-server")).Output
    $readVerif   = (Invoke-RustDeskCli -CliArgs @("--option", "verification-method")).Output
    $readApprove = (Invoke-RustDeskCli -CliArgs @("--option", "approve-mode")).Output
    Write-Log "Validacao pos-reinicio -> ID: $rustdeskId | Servidor: $readHost | Verificacao: $readVerif | Aprovacao: $readApprove"

    # 7. Salvar hash apenas apos confirmacao completa
    [System.IO.File]::WriteAllText($HashFile, $desiredHash, $Utf8NoBom)
    Write-Log "Deploy v3 concluido com sucesso! Computador: $env:COMPUTERNAME | RustDesk ID: $rustdeskId"
    exit 0
} catch {
    Write-Log "Falha inesperada durante deploy do RustDesk: $($_.Exception.Message)" "ERROR"
    exit 99
}
```

---

## 6. Build Customizado 100% Português (`e:\Rustdesk\rustdesk-api-ptbr\`)

O repositório oficial `lejianwen/rustdesk-api` inclui apenas 7 idiomas (`en`, `es`, `fr`, `ko`, `ru`, `zh_CN`, `zh_TW`). Foi criada uma build multi-stage local adicionando `pt-BR`:
- **Backend Go (`resources/i18n/pt_BR.toml`):** 34 mensagens de erro/status traduzidas.
- **Frontend Vue 3 + Element Plus (`src/utils/i18n/pt_BR.json`, `patches/i18n.js`, `patches/app.js`, `patches/index.html`):** 183 chaves traduzidas, `pt-BR` como idioma padrão e primeiro item do seletor, locale oficial `element-plus/es/locale/lang/pt-br`.
- **Templates (`patches/hello.html`, `patches/oauth_fail.html`, `patches/oauth_success.html`):** boas-vindas e telas OAuth traduzidas.
- **Imagem publicada no GHCR:** `ghcr.io/alexbuzatto/rustdesk-api-ptbr:v1.0.0` (e `:latest`) — marcar visibilidade **Public** nas configurações do pacote no GitHub para pull anônimo no Swarm/Portainer.
- **Envio alternativo offline via SSH:** `e:\Rustdesk\rustdesk-api-ptbr\deploy-servidor.ps1` usa `docker save rustdesk-api-ptbr:local | ssh root@192.168.25.230 "docker load && docker image prune -f"`.

## 7. Relacionados
- [[Memórias/Traefik Central Web Panel|Traefik Central Web Panel]]
- [[00 - Início|Início — Cofre do Conhecimento]]
