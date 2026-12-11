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
2. **Painel Web & API (`21114` HTTP por trás de HTTPS):** Cliente / Navegador → `https://rustdesk.riquest.com.br` (`443`) → Traefik Central → Traefik local de `srv-cidadeconectada` (`https://192.168.25.230:443`) → `rustdesk_api:21114` na rede `rede_cidade`.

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
1. **Baixar o instalador oficial 64-bit** em <https://github.com/rustdesk/rustdesk/releases/latest> (`rustdesk-x.x.x-x86_64.exe` ou `.msi`) e renomear para `rustdesk.exe` (ou `rustdesk.msi`).
2. **Criar compartilhamento oculto seguro** (ex.: `D:\DeployRustDesk` compartilhado como **`DeployRustDesk$`**):
   - **CRÍTICO:** **não** colocar no `SYSVOL` / `NETLOGON`, pois qualquer usuário comum (`Authenticated Users`) tem permissão de leitura e poderia abrir o `.ps1` para ver a senha fixa.
   - **Compartilhamento (Sharing Permissions):** remover `Everyone`/`Todos`; manter apenas **`Domain Computers`** (Read) e **`Domain Admins`** (Full Control).
   - **NTFS (Security):** desabilitar herança, remover `Users` / `Authenticated Users`; manter apenas **`SYSTEM`** (Full Control), **`Domain Admins`** (Full Control) e **`Domain Computers`** (Read & execute).
3. **Editar as 3 linhas no topo do `Deploy-RustDesk.ps1`:**
   - `$InstallerPath` (`\\SEU-SERVIDOR\DeployRustDesk$\rustdesk.exe`)
   - `$PublicKey` (obtida em `id_ed25519.pub`)
   - `$PermanentPassword` (senha fixa padrão das máquinas)
4. **Configurar a GPO no `gpmc.msc`:**
   - Vincular à **OU dos computadores** desejados.
   - `Configuração do Computador` → `Políticas` → `Configurações do Windows` → `Scripts (Inicialização/Encerramento)` → `Inicialização` → aba **Scripts do PowerShell** → adicionar `\\SEU-SERVIDOR\DeployRustDesk$\Deploy-RustDesk.ps1` (selecionar *Executar scripts do Windows PowerShell primeiro*).
   - *(Recomendado para SSDs rápidos)* `Configuração do Computador` → `Políticas` → `Modelos Administrativos` → `Sistema` → `Logon` → habilitar **`Sempre aguardar a rede na inicialização do computador e no logon`**.
5. **Testar e auditar:**
   - Teste manual como Administrador: `powershell.exe -ExecutionPolicy Bypass -File "\\SEU-SERVIDOR\DeployRustDesk$\Deploy-RustDesk.ps1"`
   - Logs locais em cada estação (incluindo o **ID do RustDesk**): `C:\ProgramData\RustDesk-Deploy\deploy.log`
   - Arquivo gerado para o serviço Windows (UTF-8 sem BOM): `C:\Windows\ServiceProfiles\LocalService\AppData\Roaming\RustDesk\config\RustDesk2.toml`
   - Para **rotacionar a senha padrão** no futuro, altere `$PermanentPassword` no script; o hash SHA-256 salvo em `C:\ProgramData\RustDesk-Deploy\config.hash` muda e todas as máquinas atualizam no próximo boot.

### Código completo de `Deploy-RustDesk.ps1` (`e:\Rustdesk\gpo\Deploy-RustDesk.ps1`)

```powershell
<#
.SYNOPSIS
    Instalacao e configuracao automatizada do RustDesk via GPO (Startup Script).
.DESCRIPTION
    Executa como SYSTEM na inicializacao do computador:
    1. Verifica idempotencia via hash SHA-256 da configuracao.
    2. Instala o RustDesk silenciosamente (.exe ou .msi) se ausente.
    3. Garante o servico Windows 'RustDesk' instalado.
    4. Aplica servidor ID, Relay, API e Key via '--config' e 'RustDesk2.toml' (UTF-8 sem BOM).
    5. Define senha permanente padrao e metodo de verificacao sem clique.
    6. Registra log e ID do computador em C:\ProgramData\RustDesk-Deploy\deploy.log.
#>

$ErrorActionPreference = 'Stop'

# ==============================================================================
# CONFIGURACAO (EDITE OS 3 CAMPOS MARCADOS ANTES DE PUBLICAR NA GPO)
# ==============================================================================
$InstallerPath      = '\\SEU-SERVIDOR\DeployRustDesk$\rustdesk.exe'  # Aceita .exe ou .msi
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
$InstallDir  = "C:\Program Files\RustDesk"
$RustDeskExe = Join-Path $InstallDir "rustdesk.exe"
$ConfigDir   = "C:\Windows\ServiceProfiles\LocalService\AppData\Roaming\RustDesk\config"
$TomlPath    = Join-Path $ConfigDir "RustDesk2.toml"
$StateDir    = "C:\ProgramData\RustDesk-Deploy"
$LogFile     = Join-Path $StateDir "deploy.log"
$HashFile    = Join-Path $StateDir "config.hash"
$Utf8NoBom   = New-Object System.Text.UTF8Encoding($false)

# ==============================================================================
# FUNCOES AUXILIARES
# ==============================================================================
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
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = $Utf8NoBom.GetBytes($InputText)
        $hashBytes = $sha.ComputeHash($bytes)
        return ([System.BitConverter]::ToString($hashBytes)).Replace("-", "").ToLowerInvariant()
    } finally {
        $sha.Dispose()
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
    if (-not [string]::IsNullOrWhiteSpace($Api)) {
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

function Escape-TomlSingleQuoted {
    param([string]$Value)
    if ($null -eq $Value) { return "" }
    return $Value.Replace("'", "''")
}

function Set-RustDeskToml {
    param(
        [string]$Path,
        [hashtable]$RootSettings,
        [System.Collections.Specialized.OrderedDictionary]$OptionsSettings
    )
    $lines = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $Path) {
        $rawLines = [System.IO.File]::ReadAllLines($Path, $Utf8NoBom)
        foreach ($l in $rawLines) {
            [void]$lines.Add($l)
        }
    }

    # Identifica blocos e indice da secao [options]
    $inRoot = $true
    $optionsStart = -1
    $optionsEnd = $lines.Count
    $rootUpdated = @{}
    $optUpdated = @{}

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $trimmed = $lines[$i].Trim()
        if ($trimmed -match '^\[([^\]]+)\]$') {
            $sectionName = $Matches[1].Trim()
            if ($optionsStart -ge 0 -and $optionsEnd -eq $lines.Count) {
                $optionsEnd = $i
            }
            $inRoot = $false
            if ($sectionName -eq 'options') {
                $optionsStart = $i
                $optionsEnd = $lines.Count
            }
            continue
        }

        if ($trimmed -match '^([A-Za-z0-9_-]+)\s*=') {
            $keyName = $Matches[1]
            if ($inRoot -and $RootSettings.ContainsKey($keyName)) {
                $val = Escape-TomlSingleQuoted $RootSettings[$keyName]
                $lines[$i] = "$keyName = '$val'"
                $rootUpdated[$keyName] = $true
            } elseif ($optionsStart -ge 0 -and $i -gt $optionsStart -and $i -lt $optionsEnd -and $OptionsSettings.Contains($keyName)) {
                $val = Escape-TomlSingleQuoted $OptionsSettings[$keyName]
                $lines[$i] = "$keyName = '$val'"
                $optUpdated[$keyName] = $true
            }
        }
    }

    # Insere chaves de raiz ausentes antes da primeira secao (ou ao final se nao houver secoes)
    $firstSectionIdx = $lines.Count
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i].Trim() -match '^\[([^\]]+)\]$') {
            $firstSectionIdx = $i
            break
        }
    }

    $rootInsertCount = 0
    foreach ($k in $RootSettings.Keys) {
        if (-not $rootUpdated.ContainsKey($k)) {
            $val = Escape-TomlSingleQuoted $RootSettings[$k]
            $lines.Insert($firstSectionIdx + $rootInsertCount, "$k = '$val'")
            $rootInsertCount++
        }
    }
    if ($optionsStart -ge 0) {
        $optionsStart += $rootInsertCount
        $optionsEnd += $rootInsertCount
    }

    # Cria secao [options] se ainda nao existir
    if ($optionsStart -lt 0) {
        if ($lines.Count -gt 0 -and $lines[$lines.Count - 1].Trim() -ne "") {
            [void]$lines.Add("")
        }
        [void]$lines.Add("[options]")
        $optionsStart = $lines.Count - 1
        $optionsEnd = $lines.Count
    }

    # Insere chaves ausentes dentro de [options]
    $optInsertCount = 0
    foreach ($k in $OptionsSettings.Keys) {
        if (-not $optUpdated.ContainsKey($k)) {
            $val = Escape-TomlSingleQuoted $OptionsSettings[$k]
            $lines.Insert($optionsEnd + $optInsertCount, "$k = '$val'")
            $optInsertCount++
        }
    }

    $content = ([string]::Join("`r`n", $lines.ToArray())) + "`r`n"
    [System.IO.File]::WriteAllText($Path, $content, $Utf8NoBom)
}

function Wait-ForFile {
    param(
        [string]$FilePath,
        [int]$TimeoutSeconds = 60
    )
    $elapsed = 0
    while ($elapsed -lt $TimeoutSeconds) {
        if (Test-Path -LiteralPath $FilePath) {
            return $true
        }
        Start-Sleep -Seconds 2
        $elapsed += 2
    }
    return (Test-Path -LiteralPath $FilePath)
}

function Get-RustDeskService {
    $svc = Get-Service -Name "RustDesk" -ErrorAction SilentlyContinue
    if ($null -eq $svc) {
        $svc = Get-Service -Name "rustdesk" -ErrorAction SilentlyContinue
    }
    return $svc
}

# ==============================================================================
# FLUXO PRINCIPAL
# ==============================================================================
try {
    Ensure-Directory -Path $StateDir
    Write-Log "Iniciando verificacao/deploy do RustDesk..."

    if ([string]::IsNullOrWhiteSpace($PublicKey) -or $PublicKey -like "*COLE_AQUI*") {
        Write-Log "PublicKey nao configurada no script. Abortando." "ERROR"
        exit 1
    }
    if ([string]::IsNullOrWhiteSpace($PermanentPassword) -or $PermanentPassword -like "*COLE_AQUI*") {
        Write-Log "PermanentPassword nao configurada no script. Abortando." "ERROR"
        exit 1
    }

    $installerLeaf = [System.IO.Path]::GetFileName($InstallerPath)
    $hashPayload = "$IdServer|$RelayServer|$ApiServer|$PublicKey|$PermanentPassword|$VerificationMethod|$ApproveMode|$installerLeaf"
    $desiredHash = Get-StringSha256 -InputText $hashPayload

    $currentSvc = Get-RustDeskService
    $savedHash = ""
    if (Test-Path -LiteralPath $HashFile) {
        $savedHash = ([System.IO.File]::ReadAllText($HashFile, $Utf8NoBom)).Trim()
    }

    if ((-not $ForceReapply) -and
        (Test-Path -LiteralPath $RustDeskExe) -and
        ($null -ne $currentSvc) -and
        ($currentSvc.Status -eq [System.ServiceProcess.ServiceControllerStatus]::Running) -and
        (Test-Path -LiteralPath $TomlPath) -and
        ($savedHash -eq $desiredHash)) {
        Write-Log "RustDesk ja instalado, servico ativo e configuracao atualizada (hash OK)."
        exit 0
    }

    # 1. Instalacao silenciosa se o executavel ainda nao existe
    if (-not (Test-Path -LiteralPath $RustDeskExe)) {
        Write-Log "RustDesk nao encontrado em '$RustDeskExe'. Validando instalador '$InstallerPath'..."
        if (-not (Test-Path -LiteralPath $InstallerPath)) {
            Write-Log "Instalador inacessivel em '$InstallerPath'. Verifique compartilhamento/permissoes." "ERROR"
            exit 2
        }

        $ext = ([System.IO.Path]::GetExtension($InstallerPath)).ToLowerInvariant()
        if ($ext -eq ".msi") {
            Write-Log "Executando instalacao silenciosa MSI..."
            $proc = Start-Process -FilePath "msiexec.exe" -ArgumentList "/i `"$InstallerPath`" /qn /norestart" -Wait -PassThru -NoNewWindow
            Write-Log "msiexec finalizado com codigo $($proc.ExitCode)."
        } else {
            Write-Log "Executando instalacao silenciosa EXE (--silent-install)..."
            $proc = Start-Process -FilePath $InstallerPath -ArgumentList "--silent-install" -Wait -PassThru -NoNewWindow
            Write-Log "Instalador EXE finalizado com codigo $($proc.ExitCode)."
        }

        if (-not (Wait-ForFile -FilePath $RustDeskExe -TimeoutSeconds 60)) {
            Write-Log "Timeout aguardando '$RustDeskExe' apos instalacao." "ERROR"
            exit 3
        }
    }

    # 2. Garantir servico Windows registrado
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
        if ($null -eq $currentSvc) {
            Write-Log "Nao foi possivel localizar o servico RustDesk apos --install-service." "WARN"
        }
    }

    # 3. Aplicar configuracao via --config (importacao nativa)
    $configString = New-RustDeskConfigString -HostServer $IdServer -Relay $RelayServer -Api $ApiServer -Key $PublicKey
    Write-Log "Aplicando configuracao do servidor via --config..."
    Start-Process -FilePath $RustDeskExe -ArgumentList "--config `"$configString`"" -Wait -NoNewWindow

    # 4. Garantir RustDesk2.toml no perfil LocalService (UTF-8 sem BOM)
    Ensure-Directory -Path $ConfigDir
    $rootMap = @{
        "rendezvous_server" = $IdServer
    }
    $optionsMap = [ordered]@{
        "custom-rendezvous-server" = $IdServer
        "relay-server"             = $RelayServer
    }
    if (-not [string]::IsNullOrWhiteSpace($ApiServer)) {
        $optionsMap["api-server"] = $ApiServer
    }
    $optionsMap["key"] = $PublicKey
    $optionsMap["verification-method"] = $VerificationMethod
    $optionsMap["approve-mode"] = $ApproveMode
    Write-Log "Gravando '$TomlPath' (UTF-8 sem BOM)..."
    Set-RustDeskToml -Path $TomlPath -RootSettings $rootMap -OptionsSettings $optionsMap

    # 5. Definir senha permanente padrao
    Write-Log "Aplicando senha permanente via --password..."
    $escapedPwd = $PermanentPassword.Replace('"', '\"')
    Start-Process -FilePath $RustDeskExe -ArgumentList "--password `"$escapedPwd`"" -Wait -NoNewWindow

    # 6. Reiniciar servico para efetivar configuracao e senha
    $currentSvc = Get-RustDeskService
    if ($null -ne $currentSvc) {
        Write-Log "Reiniciando servico '$($currentSvc.Name)'..."
        Restart-Service -Name $currentSvc.Name -Force
        $currentSvc.WaitForStatus([System.ServiceProcess.ServiceControllerStatus]::Running, (New-TimeSpan -Seconds 20))
    }

    # 7. Registrar ID do RustDesk e salvar hash
    $rustdeskId = "indisponivel"
    try {
        $idOutput = & $RustDeskExe --get-id 2>$null
        if (-not [string]::IsNullOrWhiteSpace($idOutput)) {
            $rustdeskId = ($idOutput | Select-Object -First 1).ToString().Trim()
        }
    } catch {
        $rustdeskId = "erro-ao-ler"
    }

    [System.IO.File]::WriteAllText($HashFile, $desiredHash, $Utf8NoBom)
    Write-Log "Deploy concluido com sucesso! Computador: $env:COMPUTERNAME | RustDesk ID: $rustdeskId"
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
