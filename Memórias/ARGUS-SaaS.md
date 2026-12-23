---
tags:
  - projeto
  - argus
  - saas
  - ciberseguranca
  - nextjs
  - prisma
data: 2026-12-11
origem: Antigravity
---

# ARGUS — Plataforma de Detecção de Vulnerabilidades e Geração de Prompts de Correção

- **Workspace:** `e:\Argus`
- **Stack:** Next.js 15.5.29 (App Router), TypeScript, Tailwind CSS 3, Prisma 6.19.3 + SQLite (`prisma/dev.db`), JWT (`jose` em cookie `HttpOnly` `argus_session`), `bcryptjs`, `zod`, `lucide-react`.

## Arquitetura Implementada

- **Identidade Visual (Dark Mode Cibersegurança):**
  - Fundo `#0A0E17`, Cards `#131B2E`, Bordas `#1E293B`, Neon Cyan `#00F0FF`, Violeta `#7000FF`.
  - Severidades: Crítica (`#FF2A5F`), Alta (`#FF8A00`), Média (`#FFD600`), Baixa/Seguro (`#00E676`).
- **Autenticação & Super Admin:**
  - Seed idempotente (`prisma/seed.ts`): `admin@argus.sec` / `Admin@1234` (`SUPER_ADMIN`).
  - Chaves de API de IA (`OPENAI`, `GEMINI`, `ANTHROPIC` e `OPENAI_COMPATIBLE` personalizado com `aiBaseUrl`, `aiModel`, `aiCustomName` e chave opcional) criptografadas com AES-256-GCM em `src/lib/crypto.ts`.
  - Telas: `/login`, `/dashboard`, `/scan/[id]`, `/perfil`, `/admin`.
- **Motor de Auditoria (`src/lib/scanners/`):**
  - `url-scanner.ts`: Headers (CSP + análise de diretivas inseguras, HSTS, X-Frame-Options, X-Content-Type-Options, Referrer-Policy, Permissions-Policy, COOP), CORS, flags de cookies, inspeção passiva de JWT (`alg: none`, sem `exp`, claims sensíveis), rotas sensíveis (`.env`, `.git/config`, `/swagger`, `/api-docs`, `/openapi.json`, `/graphql` introspection), `/robots.txt`, segredos em HTML/JS e acesso não autenticado em `/api/*`.
  - `folder-scanner.ts`: Detecção de stack (Next.js, React, Vite, Express, NestJS, Electron, Tauri, Prisma, Supabase, Firebase, Python, Rust, Docker, SQLite), contexto de código (±10 linhas mascarado), `.argusignore`, segredos hardcoded, `NEXT_PUBLIC_*`/`VITE_*`/`REACT_APP_*` sensíveis, Supabase RLS em `.sql`, `firestore.rules`, Prisma `$queryRawUnsafe`/`$executeRawUnsafe`, Docker root user, Electron, Tauri, Node, Python e SQLite.
  - `skills/`: Registro extensível + skills nativas `osv-sca.ts` (API OSV.dev para `package-lock.json`, `package.json`, `requirements.txt`, `Cargo.lock`) e `git-history.ts` (varredura de segredos em commits anteriores via `git log -n 30`).
- **Telemetria, Score, Diff & Triagem (`src/lib/scans/`):**
  - Streaming SSE em tempo real (`POST /api/scans/stream`), Security Score `0–100`, comparação entre re-scans (`diff.ts`), supressão persistente (`SuppressedFinding` para `FALSE_POSITIVE` / `ACCEPTED_RISK` via `PATCH /api/vulnerabilities/[id]`) e exportação `.md`/`.json`.
- **Geração de Prompts (`src/lib/ai/`):**
  - Schema JSON estrito validado por Zod (`schema.ts`) com contexto de código + stack detectada e fallback determinístico (`LOCAL_ENGINE`).

## Fluxo Obrigatório de Entrega (Docker + GitHub)

- **Repositório GitHub (Privado):** `https://github.com/alexbuzatto/Argus` (branch `main`, tags `vX.Y.Z`).
- Ao finalizar qualquer entrega ou release em `e:\Argus` (também documentado em `e:\Argus\AGENTS.md`), executar sempre:
  1. Bump de versão em `package.json` + validação (`npx tsc --noEmit`, testes e `npm run build`).
  2. Build Docker `linux/amd64` + smoke test local + `docker push --platform linux/amd64` para `ghcr.io/alexbuzatto/argus:latest` e `:vX.Y.Z`.
  3. Conferir `git status` (nunca incluir `.env`, `prisma/*.db` ou credenciais) → `git add -A` → `git commit` → `git tag -f vX.Y.Z` → `git push origin main --tags`.

## Comandos Principais

```powershell
cd e:\Argus
npm run dev        # Desenvolvimento
npm run build      # Build de produção
npm run start      # Servidor de produção
npm run db:migrate # Migrations Prisma
npm run db:seed    # Seed Super Admin
```

## Docker & Deploy (GHCR + Portainer Swarm `srv-app4`)

- **Imagens publicadas:** `ghcr.io/alexbuzatto/argus:latest` e `ghcr.io/alexbuzatto/argus:v1.0.16` (`linux/amd64`, digest `sha256:b4a926718f21e7ca25321d2ab55ff5e5dd8d4bdcb4fab88268b785dc99d706fb`).
  - `v1.0.2`: auditoria pós-login por e-mail/senha, detector `EXCESSIVE_DATA_EXPOSURE`, Regra de Ouro nos prompts, recomendador inteligente de IA/MCPs, seletor nativo de pasta e healthcheck IPv4 em `127.0.0.1:3000/login`.
  - `v1.0.3`: versão visível (`src/lib/version.ts`) no cabeçalho, rodapé e `/login`; badge/alerta `PÓS-LOGIN ATIVO` em tempo real na telemetria SSE; banner `Auditoria Pós-Login Realizada` e badge `PÓS-LOGIN` nos achados em `/scan/[id]`; e contexto explícito pós-login na `visao_geral` e nos prompts.
  - `v1.0.4`: botão **Testar Novamente** (com comparação automática via `previousScanId`) e selo `PÓS-LOGIN` direto em **Auditorias Recentes** no `/dashboard`; cache seguro em `sessionStorage` para re-teste pós-login em 1 clique na aba aberta; e `QuickReauthModal` pedindo apenas a senha caso a sessão da aba tenha expirado (também integrado ao **Re-executar e Comparar** em `/scan/[id]`).
  - `v1.0.5`: varredura de pastas **100% local no navegador** via File System Access API (`showDirectoryPicker` + `folder-core.ts` / `browser-folder-scanner.ts`), pulando `node_modules`/`.git` antes de abrir e eliminando o aviso do Chrome de upload em massa; nenhum arquivo de código-fonte sai do PC do usuário (apenas achados mascarados e lista de pacotes para checagem OSV.dev vão ao servidor via `clientFolderAudit`).
  - `v1.0.6`: redução de falsos positivos (`__tests__`, comentários em `.go`/`.ts`, `<style dangerouslySetInnerHTML>` CSS estático, `docker/examples` com credencial trivial, diferenciação de Prisma `$queryRawUnsafe`/`$executeRawUnsafe` estático/`$1` como `BAIXA` vs interpolação dinâmica `${...}` como `CRITICA`), mascaramento de fallbacks `||` / `??` em `codeContext` (`redact.ts`), correção de evidência `db-connection-uri`, trava anti-omissão em `enrichAndSortReport` e `prompt_correcao_geral` consolidado deterministicamente via `buildConsolidatedGeneralPrompt` + `prompt-format.ts` (com `REGRA DE OURO` 1 única vez no topo).
  - `v1.0.7`: botão **Copiar Prompt: <FILTRO> (N)** no topo e na barra de filtros de `/scan/[id]` + alternância **Filtro vs Geral** no preview expansível (`buildFilteredRemediationPrompt` em `prompt-format.ts`, `CopyButton` com variante `accent`, e `ScanResultClient.tsx`), consolidando instantaneamente apenas as falhas abertas da severidade filtrada com `REGRA DE OURO` única no topo e zero chamadas extras.
  - `v1.0.8`: painel transparente **Metodologia, Técnicas e Testes Executados** (`src/lib/scanners/methodology.ts` + `execute-scan.ts` + `src/app/scan/[id]/page.tsx` + `ScanResultClient.tsx` + exportação `.md`) detalhando escopo local vs. servidor/HTTP, papel exato da IA vs. motor determinístico (`LOCAL_ENGINE`) e checklist completo de cada teste executado com status (`✓ Passou`, `⚠ N alerta(s)`, `— Não aplicável`).
  - `v1.0.9`: **isolamento estrito de testes por usuário** (incluindo `SUPER_ADMIN`): todas as listagens, visualizações, comparativos, mutações de status (`PATCH /api/vulnerabilities/[id]`) e exclusões (`DELETE /api/scans/[id]`) filtram estritamente por `userId === usuário autenticado` (`src/app/dashboard/page.tsx`, `src/app/api/scans/route.ts`, `src/app/scan/[id]/page.tsx`, `src/app/api/scans/[id]/route.ts`, `src/app/api/vulnerabilities/[id]/route.ts`), `execute-scan.ts` valida posse de `previousScanId` antes de vincular diffs e `AppShell.tsx` limpa credenciais temporárias em `sessionStorage` no logout (`clearAllTargetAuthSessions()`). `/admin` mantém gestão apenas de contas de usuário sem expor scans de terceiros.
  - `v1.0.10`: **limpeza geral e por seleção com backup local `.zip` por usuário**: checkboxes individuais + `Selecionar todos`, botões **Apagar Selecionados (N)** e **Limpar Tudo** no `/dashboard` (`DashboardClient.tsx`), modal interativo (`DeleteScansModal.tsx`) perguntando antes de apagar se deseja salvar backup compactado em pasta local via `window.showSaveFilePicker` (com fallback para download padrão) e garantindo que nenhum teste seja removido se o backup falhar ou for cancelado; gerador PKZIP nativo sem dependências (`zip-builder.ts` + `backup.ts` com `README-BACKUP.md`, `backup-completo.json` e `scans/.../relatorio.md` + `dados.json`) e endpoints `POST /api/scans/backup` e `DELETE /api/scans/bulk` isolados por `userId`.
  - `v1.0.11`: **Catálogo Dinâmico de Técnicas & Skills (`AuditSkill`) + Menu Exclusivo `SUPER_ADMIN` (`/admin/skills`) + Detectores de Código Capado, Erros Engolidos, Redundância DRY & Dead Code**: migration `20261218150000_add_audit_skills` e seed idempotente de 14 skills nativas (`src/lib/skills/defaults.ts` + `repository.ts` com cache em memória e invalidação imediata); interface `/admin/skills` (`AdminSkillsClient.tsx` + `/api/admin/skills/*`) com cards editáveis, switch ativar/desativar, restaurar padrão, teste regex anti-ReDoS ao vivo (`safe-regex.ts`) e importador de `SKILL.md` (`parseSkillMarkdown`); motor isomórfico `quality-core.ts` (browser + servidor) para código capado/stubs (`ai-slop-stub-detector`), erros engolidos (`silent-failure-hunter`), duplicação mini-JSCPD (`dry-duplication-detector`), imports órfãos/blocos mortos (`unused-imports-dead-blocks`) e regras `CODE_PATTERN` + sondas `HTTP_PROBE` dinâmicas em `url-scanner.ts`; diretrizes `AI_DIRECTIVE` injetadas no `SYSTEM_PROMPT` e nos prompts gerados exigindo refatoração cirúrgica e isomórfica sem quebrar funções existentes.
  - `v1.0.12`: **Prompt Principal Imutável + Override Oficial (`customPromptInstruction`) + Sugestão Assistida por IA por Card de Skill**: migration `20261218160000_add_skill_custom_prompt` adicionando `customPromptInstruction` na tabela `AuditSkill` sem nunca sobrescrever o `promptInstruction` original fixo; `repository.ts` aplica `customPromptInstruction ?? promptInstruction` como oficial; serviço `src/lib/skills/ai-suggest.ts` + `POST /api/admin/skills/[id]/ai-suggest` (com fallback determinístico local caso não haja chave de IA) recebe o pedido do `SUPER_ADMIN` em linguagem natural, gera proposta baseada obrigatoriamente no prompt original (nunca do zero) com lista do que foi incorporado; `AdminSkillsClient.tsx` exibe badges `PROMPT ORIGINAL` vs `PROMPT PERSONALIZADO (OFICIAL)`, modal dedicado **Sugestão com IA** (preview + **Aplicar e Salvar como Oficial**) e botão **Redefinir Original** (`PATCH` `{ action: "RESET_PROMPT" }`).
  - `v1.0.13`: **Consolidação de Limpeza & Código (Opção 2) + Filtro Dedicado + `/skills` Aberto em Modo Leitura para Todos**: `quality-core.ts` consolida ocorrências múltiplas de cada categoria de limpeza (`CODE_STUB`, `SILENT_FAILURE`, `CODE_DUPLICATION`, `DEAD_CODE`) em no máximo 1 card único com todas as localizações (`consolidateQualityFindings`); `execute-scan.ts` e `PATCH /api/vulnerabilities/[id]` calculam o `Security Score` apenas sobre falhas abertas de Segurança (`isCodeQualityCategory` em `scanners/utils.ts`); `ScanResultClient.tsx` ganha abas/filtro dedicado **Todos / Segurança / Limpeza & Código** integrando cópia instantânea e preview por domínio; `middleware.ts`, `AppShell.tsx`, `src/app/skills/page.tsx`, `src/app/admin/skills/page.tsx` (redirect) e `AdminSkillsClient.tsx` liberam o catálogo `/skills` para todos os usuários autenticados em modo somente visualização (botão **Ver Detalhes**), mantendo todas as mutações restritas a `SUPER_ADMIN` (`/api/admin/skills/*` com `requireSuperAdmin()`).
  - `v1.0.14`: **Paginação Completa em Todas as Listagens**: componente reutilizável `<Pagination />` (`src/components/Pagination.tsx` + `buildPaginationRange`) com navegação numérica, reticências inteligentes, resumo `Exibindo X–Y de Z` e seletor de itens por página; `/dashboard` (`DashboardClient.tsx`, `dashboard/page.tsx`, `GET /api/scans?page=&limit=`) convertido para paginação server-side (`10/20/50`) mantendo isolamento por `userId` e KPIs agregados reais via Prisma `aggregate`; `/scan/[id]` (`ScanResultClient.tsx`) paginado (`5/10/20/50`, reset ao trocar filtros, mantendo cópia global/filtrada/selecionada sobre todo o conjunto); `/skills` (`AdminSkillsClient.tsx`) paginado (`8/12/24`); e `/admin` (`AdminClient.tsx`) paginado (`10/20/50`).
  - `v1.0.15`: **Correção de Layout no Cabeçalho de Resultados (`/scan/[id]`)**: reorganizado o topo de `ScanResultClient.tsx` em largura total (navegação + badges de contexto, título com `break-words` e pills de `skills`/stack) e uma barra dedicada logo abaixo para os botões de ação (**Copiar Prompt Geral**, **Copiar Prompt: `<FILTRO>`**, **Copiar Selecionados**, **Re-auditar/Re-executar**, **`.md`**, **`.json`**), eliminando o esmagamento lateral ao ativar filtros.
  - `v1.0.16`: **OWASP Top 10 / CWE, Auditoria TLS/SSL & DNS, Análise de Rotas de API, Open Redirect / Rate Limit & PDF Executivo**: `src/lib/scanners/owasp.ts` (mapeamento `OWASP A01–A09` + `CWE` exibido nos cards, `.md` e relatório executivo HTML/PDF com escape anti-XSS via botão **PDF** em `ScanResultClient.tsx`); `src/lib/scanners/tls-dns-checker.ts` (validade do certificado TLS, protocolos legados TLS 1.0/1.1, HTTP sem TLS e registros DNS SPF/DMARC em domínios públicos, ignorando localhost/IPs privados); `src/lib/scanners/api-route-analyzer.ts` (isomórfico browser + servidor para rotas Next.js mutantes `POST/PUT/PATCH/DELETE` sem auth guard ou validação de schema e sinks `eval`/`exec` com entrada da requisição); checagens defensivas de Open Redirect (`redirect: "manual"` com `example.invalid`) e headers de Rate Limit na rota de login em `url-scanner.ts`; tudo refletido em `methodology.ts`.
- **Stack Swarm:** `docker-compose.server.yml` (domínio `argus.riquest.com.br`, rede `rede_riquet3`, volume `argus_data`).
- **Pitfall Docker Desktop 29.x + GHCR:** usar `--platform linux/amd64` no `docker push` para evitar que o attestation manifest OCI seja rejeitado com `denied` pelo GHCR:
  ```powershell
  docker build --platform linux/amd64 -t ghcr.io/alexbuzatto/argus:latest -t ghcr.io/alexbuzatto/argus:v1.0.16 .
  docker push --platform linux/amd64 ghcr.io/alexbuzatto/argus:latest
  docker push --platform linux/amd64 ghcr.io/alexbuzatto/argus:v1.0.16
  ```
