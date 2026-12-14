---
tags: [zapsender, vulcano, youtube, cotas, scheduler, compliance]
data: 2026-12-07
origem: Antigravity
---

# ZapSender — Correção do Diretor Vulcano (Cotas Diárias e YouTube) — `v3.8.24`

## Diagnóstico na Produção (`https://zapsender.riquest.com.br`)
1. **Canal YouTube saudável:** `jogadoreshistoricos` (`@jogadoreshistoricos-e5o`, ID `UCXUUt-4-bPJJh8yS6ef03jg`) conectado em `/omnichannel` sem erros de token/expiração.
2. **Causas operacionais imediatas:**
   - Todas as 3 demandas de YouTube (`Adílio`, `Zico & Melhores Momentos Históricos`, `Romário & Copa de 1994`) estavam **`PAUSED`** com **Auto-Curadoria desligada** (`Somente Demanda Manual`), resultando em `0 ativa(s)` para YouTube.
   - A VPS ainda estava sem deploy das releases recentes (`v3.8.22` fallback `INBOX_DRAFT` TikTok, `v3.8.23` botão IA no Briefing, e `v3.8.24`).
3. **Falhas estruturais identificadas no código:**
   - **Cotas não cumpridas até o fim do dia:** `minIntervalHours` rígido e agendamento `PEAK_TIMES` empurravam publicações restantes do dia para o dia seguinte; estratégia `PRIMARY_CHANNEL_ONLY` ou `SKIP` podia pular canais com cota livre.
   - **Cooldown falso no Scheduler:** demandas já em `activeWorkers` eram re-selecionadas, falhavam com `"já está em execução"` e ganhavam 30 min de cooldown; erros recuperáveis de mineração também bloqueavam a demanda por 30 min inteiros.
   - **Erro `HTTP 422 [VIDEO_TOO_LONG]`:** `scoutVideo` só barrava `< 120s` e aceitava vídeos > 90 min (ex.: 101.2 min e 125.3 min).
   - **Falsos positivos de Compliance:** rejeição excessiva de conteúdos de futebol histórico (`Copa de 1994`) com especulação genérica sobre imagem/FIFA mesmo quando não era emissora oficial, com pool de apenas 3 candidatos e sem re-busca automática em podcasts.

## Correções Implementadas (`v3.8.24`)
- **[VulcanoDemandService.ts](file:///e:/ZapSender/apps/api/src/services/video/VulcanoDemandService.ts):**
  - `getEffectiveMinIntervalHours`: comprime dinamicamente o intervalo mínimo (piso `0.5h`) quando `remainingToday * baseHours` excede as horas restantes até 23:00 BRT.
  - `getNextSchedulableDemands`: prioriza por maior déficit diário restante após demandas com 0 posts hoje.
- **[vulcanoAutonomousScheduler.ts](file:///e:/ZapSender/apps/api/src/workers/vulcanoAutonomousScheduler.ts):**
  - Exclui `activeWorkers` antes de selecionar demandas e remove cooldown para erros de ocupado/cota.
  - Cooldown curto de 5 min em erros recuperáveis de mineração quando há déficit diário.
  - Alerta explícito do `DIRETOR` no HUD (a cada 30 min) quando há canal conectado com cota livre e nenhuma demanda ativa vinculada.
- **[VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts):**
  - Filtro rígido `SUPOCLIP_HARD_MAX_SEC = 85 * 60` (5100s) em `scoutVideo`.
  - Pool ampliado para 6 candidatos com re-busca automática (`podcast entrevista`) se o Compliance vetar todos os candidatos iniciais.
  - Em `distributeAcrossActiveNetworks`: impede `SKIP` e promove `PRIMARY_CHANNEL_ONLY` para `STAGGERED_PEAK_HOURS` quando outros canais ainda têm cota livre; publica imediatamente hoje se o próximo horário de pico cair para amanhã com cota diária ainda pendente.
- **[VulcanoComplianceAndCouncilService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoComplianceAndCouncilService.ts):**
  - Ajuste de prompt pré-corte para não vetar podcasts/entrevistas/canais biográficos ou dos próprios ex-atletas apenas por citarem Copa de 1994, clubes ou jogadores.

## Validação
- `npx tsc --noEmit`: `exit 0`.
- `npx vitest run` (7 arquivos de teste, 65 testes): `65/65` passando.

---

# Atualização `v3.8.25` — Continuidade sem Curador, Circuit-Breaker IA, Saneamento & Visibilidade

## Melhorias Implementadas (`v3.8.25`)
1. **Continuidade automática com Curador Editorial desativado:**
   - [VulcanoDemandService.ts](file:///e:/ZapSender/apps/api/src/services/video/VulcanoDemandService.ts): `renewExpiredActiveDemands` renova automaticamente janelas vencidas de demandas `ACTIVE` em vez de marcá-las como `COMPLETED`.
   - [vulcanoAutonomousScheduler.ts](file:///e:/ZapSender/apps/api/src/workers/vulcanoAutonomousScheduler.ts): quando `VulcanoEditorialCuratorService.isCuratorEnabled()` é `false`, executa `renewExpiredActiveDemands()` e registra log no HUD do Diretor.
2. **Estorno automático de cota e saneamento de agendamentos zumbis:**
   - [VulcanoDemandService.ts](file:///e:/ZapSender/apps/api/src/services/video/VulcanoDemandService.ts): `revokeFailedPublication` estorna cotas de hoje quando um post falha definitivamente (preservando outras redes que tiveram sucesso em publicações multi-canal).
   - [omnichannelService.ts](file:///e:/ZapSender/apps/api/src/services/omnichannel/omnichannelService.ts): chama `revokeFailedPublication` quando `executeScheduledPost` (disparo único) termina em `FAILED`.
   - [omnichannelScheduleWorker.ts](file:///e:/ZapSender/apps/api/src/workers/omnichannelScheduleWorker.ts): saneia posts `SCHEDULED` órfãos (`scheduledFor: null` > 30 min ou vencidos > 72h) marcando-os como `FAILED` e estornando cota.
   - [VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts): fallback de `OmnichannelPost` em `getConsolidatedQueueTasks` garantindo visibilidade de `Agendados` + retorno de `channelQuotas` e `supoClipProvidersInCooldown`.
3. **Circuit-Breaker de IA no SupoClip & Modo Ágil:**
   - [SupoClipIntegrationService.ts](file:///e:/ZapSender/apps/api/src/services/video/SupoClipIntegrationService.ts): `markProviderFailed` / `isProviderInCooldown` / `getProvidersInCooldown` colocam provedor em cooldown de 60 min após `429` ou falha transitória, pulando até provedor `USE_SPECIFIC` em `VIDEO_CLIPPING` na sincronização seguinte; `markProviderSuccess` limpa o cooldown.
   - [VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts): aciona `markProviderFailed` em falhas transitórias de IA e rebaixa `processingMode: 'quality'` em demandas autônomas para `'balanced'` (ou `'fast'` sob cooldown).
4. **Transparência no Painel Web:**
   - [VulcanoTaskListClean.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoTaskListClean.tsx): aba `Tarefas & Fila` abre em `Todas`, exibe faixa de **Cotas Diárias por Canal Conectado**, alerta de Circuit-Breaker e aviso explícito quando todas as demandas estão pausadas.
   - [VulcanoAgentWarRoom.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoAgentWarRoom.tsx): aviso na faixa `Regras de IA Ativas` quando `VIDEO_CLIPPING` está dedicado e banner 1-clique quando todas as demandas estão pausadas.

## Validação (`v3.8.25`)
- `apps/api`: `npx tsc --noEmit` (`exit 0`).
- `apps/web`: `npx tsc --noEmit` (`exit 0`).
- `npx vitest run` (9 arquivos de teste, 84 testes): `84/84` passando.

---

# Atualização `v3.8.27` — Expurgo Multi-Agente de Tarefas Órfãs/Inativas no SupoClip

## Regra Implantada (`v3.8.27`)
- **Cadeia `Inventário de Demandas Ativas → Diretor Vulcano → Agente Faxineiro → SupoClip`:**
  - [VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts):
    - `buildActiveDemandsInventory(userId)` separa demandas verdadeiramente `ACTIVE` de demandas `PAUSED`/`COMPLETED`.
    - `evaluateSupoClipTaskOwnership(task, taskClips, inventory, activeWorkerTaskIds)` marca obrigatoriamente para expurgo (`PURGE_DELETED_OR_ORPHAN`, `PURGE_INACTIVE_DEMAND` ou `PURGE_BELOW_MIN_SCORE`) qualquer tarefa no SupoClip cujo vínculo não pertença a uma demanda ativa válida (ou cujos clipes estejam todos abaixo do score mínimo da demanda ativa).
    - `runAutonomousCleanupSweep` apaga clipes e tarefas órfãs no SupoClip (preservando sempre mídias referenciadas por posts `SCHEDULED` no banco, fila `Falhas` ou worker ativo) e registra handshake explícito `DIRETOR → FAXINEIRO` no Chat Operacional Ao Vivo.
  - [video.ts](file:///e:/ZapSender/apps/api/src/routes/video.ts):
    - `GET /api/video/demands` agora respeita `VulcanoEditorialCuratorService.isCuratorEnabled()` (renovando demandas ativas vencidas quando o Curador está desligado).
    - `PUT /api/video/demands/:id` (quando muda para `PAUSED`/`COMPLETED`) e `DELETE /api/video/demands/:id` disparam `runAutonomousCleanupSweep({ triggerSource: 'demand_change' })` imediatamente.
- **Imagens Docker Publicadas (`ghcr.io/alexbuzatto`):**
  - `zapsender-api:v3.8.27` + `:latest`
  - `zapsender-web:v3.8.27` + `:latest`

## Validação (`v3.8.27`)
- `apps/api`: `npx tsc --noEmit` (`exit 0`).
- `npx vitest run` (5 suítes incluindo [vulcanoOrphanSupoClipCleanup.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoOrphanSupoClipCleanup.test.ts)): `5/5` arquivos e `42/42` testes passando.

---

# Atualização `v3.8.28` — Anti-Ociosidade Pós-Faxina & Login Automático (SSO) no SupoClip

## Melhorias Implementadas (`v3.8.28`)
1. **Anti-Ociosidade Pós-Faxina e Watchdog de 2 Minutos:**
   - [vulcanoAutonomousScheduler.ts](file:///e:/ZapSender/apps/api/src/workers/vulcanoAutonomousScheduler.ts):
     - Novo `wakeUpVulcanoScheduler` (com debounce e proteção `isCheckInProgress` / `pendingWakeupAfterCheck`) para acordar imediatamente a esteira após ativar/criar demanda ou concluir faxina — nunca pausando nenhuma demanda.
     - Novo `runIdleWatchdogTick` rodando a cada 2 minutos (`IDLE_WATCHDOG_INTERVAL_MS`): se houver 0 workers ativos e existir demanda ativa elegível (ou buffer abaixo do alvo com `autoPrefillBuffer`), dispara o ciclo imediatamente.
     - Em `executeAutonomousCheck`, quando `runAutonomousCleanupSweep` libera tarefas/clipes, os cooldowns são limpos e o Diretor registra retorno imediato às demandas ativas.
   - [video.ts](file:///e:/ZapSender/apps/api/src/routes/video.ts): rotas `POST /vulcano/cleanup-sweep`, `POST /vulcano/failed/cleanup`, `POST /demands`, `PUT /demands/:id` e `DELETE /demands/:id` agora acionam `wakeUpVulcanoScheduler`.
   - [VulcanoAgentWarRoom.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoAgentWarRoom.tsx): card superior passa a exibir `Em Produção (SupoClip)` com indicador pulsante quando há workers ativos e `0` cortes finalizados na esteira.
2. **Login Automático (SSO) no SupoClip & Correção SQL:**
   - [SupoClipIntegrationService.ts](file:///e:/ZapSender/apps/api/src/services/video/SupoClipIntegrationService.ts):
     - Corrigido nome da tabela nos fallbacks SQL de `"clips"` para `"generated_clips"` (`deleteTask` e `deleteClip`).
     - Adicionados `getBetterAuthSecret`, `signBetterAuthSessionToken` (HMAC-SHA256 `base64` padrão + `encodeURIComponent`, compatível com `better-call@1.3.5` / `better-auth@1.6.9`), `resolveSharedCookieDomain` (`.riquest.com.br` com proteção contra localhost/IP/sufixo público) e `createAutoLoginSession`.
   - [video.ts](file:///e:/ZapSender/apps/api/src/routes/video.ts): nova rota autenticada `POST /api/video/supoclip/sso-session` que grava o cookie `__Secure-better-auth.session_token` (`HttpOnly`, `Secure`, `SameSite=None`, `Domain=.riquest.com.br`, `encode: v => v`).
   - [SupoClipUnifiedFrame.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/SupoClipUnifiedFrame.tsx): provisiona o cookie SSO antes de montar o `<iframe>` do SupoClip e ao clicar em Recarregar.
   - [portainer-stack-riquest.yml](file:///e:/ZapSender/portainer-stack-riquest.yml): adicionada env `SUPOCLIP_BETTER_AUTH_SECRET` e atualizadas tags para `v3.8.28`.

## Validação (`v3.8.28`)
- `apps/api`: `npx tsc --noEmit` (`exit 0`).
- `apps/web`: `npx tsc --noEmit` (`exit 0`).
- `npx vitest run` (5 suítes incluindo [vulcanoAntiIdleAndSupoClipSso.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoAntiIdleAndSupoClipSso.test.ts)): `5/5` arquivos e `52/52` testes passando.

---

# Atualização `SupoClip v1.1.6` + `ZapSender v3.8.29` — Transcrição Whisper via API em Cascata

## Gargalo Diagnosticado na VPS
- Anteriormente, `portainer-stack-supoclip.yml` usava `TRANSCRIPTION_PROVIDER=whisper` e `WHISPER_MODEL=base` rodando **localmente na CPU** (PyTorch) em `supoclip_worker` (`2 vCPU / 2 GB RAM`), serializado por `_WHISPER_LOCK` — fazendo 2+ jobs simultâneos travarem em `processing`/`queued` (`25%` / `30% Generating transcript...`).

## Correções Implementadas
1. **SupoClip Backend (`v1.1.6` em `E:\supoclip\backend`):**
   - [transcription.py](file:///E:/supoclip/backend/src/media/transcription.py): implementada cascata remota sem `_WHISPER_LOCK` (`Groq Whisper API whisper-large-v3-turbo → FreeLLMAPI /v1/audio/transcriptions → Legendas YouTube → Whisper local`), com normalização de `words[]` para legendas palavra-a-palavra e fatiamento automático em blocos `<= 23 MB` (16kHz 32kbps MP3).
   - [config.py](file:///E:/supoclip/backend/src/config.py), [runtime_settings.py](file:///E:/supoclip/backend/src/runtime_settings.py), [admin.py](file:///E:/supoclip/backend/src/api/routes/admin.py): adicionadas chaves `GROQ_API_KEY`, `WHISPER_API_BASE_URL`, `WHISPER_API_KEY`, `WHISPER_API_MODEL` e provider `whisper_api` (com fallback automático mesmo se `TRANSCRIPTION_PROVIDER=whisper` via `WHISPER_API_AUTO=True`).
   - [portainer-stack-supoclip.yml](file:///e:/ZapSender/portainer-stack-supoclip.yml): atualizado para `supoclip-backend:v1.1.6`, `TRANSCRIPTION_PROVIDER=whisper_api`, `WHISPER_MODEL=tiny`, `WHISPER_API_BASE_URL=https://freellmapi.riquest.com.br/v1`, `WHISPER_API_MODEL=auto`.
   - Imagem publicada: `ghcr.io/alexbuzatto/supoclip-backend:v1.1.6` (`:latest`).
2. **ZapSender (`v3.8.29`):**
   - [SupoClipIntegrationService.ts](file:///e:/ZapSender/apps/api/src/services/video/SupoClipIntegrationService.ts): `syncAIProviderToSupoClip` passa a sincronizar `GROQ_API_KEY` e `WHISPER_API_*` (FreeLLMAPI) com o SupoClip (com retry retrocompatível se falar com imagem antiga que retorne HTTP 400 `Unsupported setting key`).

## Validação
- SupoClip (`E:\supoclip\backend`): `pytest --noconftest --no-cov` (incluindo [test_transcription_whisper_api_cascade.py](file:///E:/supoclip/backend/tests/unit/test_transcription_whisper_api_cascade.py)): `25/25` passando (`exit 0`).
- FreeLLMAPI `/v1/audio/transcriptions`: verificado ao vivo com `HTTP 200` (`auto`, `whisper-large-v3-turbo`, `whisper-1`).
- ZapSender: `apps/api` e `apps/web` `npx tsc --noEmit` (`exit 0`) e `npx vitest run` (5 suítes): `53/53` passando.

---

# Atualização `SupoClip v1.1.7` + `ZapSender v3.8.33` — Opção A (Híbrido 16:9/Shorts, Caçador 4 Níveis & SLA Diário)

## Correções Implementadas
1. **SupoClip Backend (`v1.1.7` em `E:\supoclip\backend`):**
   - [clip_duration.py](file:///E:/supoclip/backend/src/clip_duration.py): adicionado preset `"extended"` (`120–360s`, ideal `150–300s`, 2–6 min) para cortes narrativos horizontais 16:9.
   - [common.py](file:///E:/supoclip/backend/src/media/common.py), [video_utils.py](file:///E:/supoclip/backend/src/video_utils.py), [tasks.py](file:///E:/supoclip/backend/src/api/routes/tasks.py), [clip_service.py](file:///E:/supoclip/backend/src/services/clip_service.py): adicionado `normalize_output_format` mapeando `"horizontal"`/`"16:9"`/`"16:9_HORIZONTAL"`/`"original"` → `"original"` em vez de cair silenciosamente para `"vertical"`.
   - Publicada imagem `ghcr.io/alexbuzatto/supoclip-backend:v1.1.7` (`:latest`) e atualizado [portainer-stack-supoclip.yml](file:///e:/ZapSender/portainer-stack-supoclip.yml).
2. **ZapSender (`v3.8.33`):**
   - [SupoClipIntegrationService.ts](file:///e:/ZapSender/apps/api/src/services/video/SupoClipIntegrationService.ts): adicionado `normalizeSupoClipOutputFormat` (`'horizontal'` → `'original'`) e suporte a `clipLength: 'extended'`.
   - [omnichannelService.ts](file:///e:/ZapSender/apps/api/src/services/omnichannel/omnichannelService.ts): `publishPost` persiste `isShorts` e `title` do YouTube em `resultsJson`; `executeScheduledPost` lê esses metadados (acabando com `isShorts: true` fixo em agendamentos horizontais).
   - [VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts):
     - **Mineração em 4 Níveis:** queries limpas/rotativas (`buildScoutSearchPlan`), `ytsearch40`, motor secundário `searchYouTubeFallbackCandidates` (YouTube Data API v3 + fallback HTML `ytInitialData`), ampliação de duração `2–85` min, pautas irmãs (`buildChannelRescueQueries`) sem pausar demandas e **remoção definitiva do fallback `5YBnGeUmORk`** com diagnóstico explícito do funil.
     - **Decisão Híbrida 9:16 vs 16:9:** `decideHybridVideoFormat` escolhe `16:9_HORIZONTAL` (`original` + `extended` + `isShorts: false`) para fontes longas/entrevistas/documentários no YouTube e `9:16_VERTICAL` para picos curtos/TikTok; inclui fallback automático `vertical (0 clipes)` → `16:9_HORIZONTAL` e remoção defensiva de `#Shorts` em publicações 16:9.
     - **SLA Diário (`>= 17h BRT`):** `isQuotaRescueWindow` reduz nota mínima de corte (`70%` → `58%`) e força disparo imediato no mesmo dia quando `usedToday === 0`.
   - [vulcanoAutonomousScheduler.ts](file:///e:/ZapSender/apps/api/src/workers/vulcanoAutonomousScheduler.ts): cooldown curto de `5 min` em janela de resgate (`>= 17h BRT`).

## Validação
- SupoClip (`E:\supoclip\backend`): `pytest --noconftest --no-cov` (4 suítes incluindo [test_horizontal_and_extended_clips.py](file:///E:/supoclip/backend/tests/unit/test_horizontal_and_extended_clips.py)): `27/27` passando (`exit 0`).
- ZapSender: `apps/api` e `apps/web` `npx tsc --noEmit` (`exit 0`) e `npx vitest run` (7 suítes incluindo [vulcanoHybridScoutAndSla.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoHybridScoutAndSla.test.ts)): `61/61` passando.
