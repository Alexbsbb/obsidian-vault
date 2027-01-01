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


---

# Atualização `SupoClip v1.1.8` + `ZapSender v3.8.36` — Duração Contextual, Horizontal 16:9 Real (sem 30s) e Rigor Factual de Entidades

## Problemas Corrigidos
1. Cortes horizontais `16:9` saindo curtos (~30s) em vídeos longos por exemplos/regras enviesados (`<= 35s`, `optimalSeconds: 25`, cache compartilhado sem diferenciar `output_format` e limite de renderização).
2. Duração fixa aplicada a todos os vídeos e cortes interrompendo frases/assuntos no meio.
3. Títulos, hooks, legendas e primeiro comentário trocando nomes de jogadores/entidades sem lastro na fonte/transcrição (ex.: chamar Amaral de Sávio em vídeo do drible do Romário sobre o Amaral).

## Correções Implementadas
1. **SupoClip Backend (`v1.1.8` em `E:\supoclip\backend`):**
   - [clip_duration.py](file:///E:/supoclip/backend/src/clip_duration.py): `"extended"` ajustado para `90–480s` (alvo `150–360s`) e criado preset `"contextual"` (`20–180s`, alvo `35–120s`) guiado pelo arco narrativo natural de cada vídeo.
   - [common.py](file:///E:/supoclip/backend/src/media/common.py) e [timeline.py](file:///E:/supoclip/backend/src/media/timeline.py): `CLIP_END_SENTENCE_EXTENSION_SECONDS` ampliado para `12.0s`; normalização sem acentos + novos marcadores/anafóricos em PT-BR (`tipo`, `entao`, `como eu disse`, etc.); pausa natural `>= 1.1s` tratada como fronteira de fim de pensamento.
   - [ai.py](file:///E:/supoclip/backend/src/ai.py): prompts distintos para modo narrativo `16:9` e `contextual`; regra rígida `ENTITY & NAME FIDELITY`; injeção do `Source Video Title` como ground-truth; `_choose_repaired_bounds` priorizando término em pontuação `.!?`; `_sanitize_ungrounded_hook_title` descartando `hook_title` com nomes inventados.
   - [transcription.py](file:///E:/supoclip/backend/src/media/transcription.py), [video_service.py](file:///E:/supoclip/backend/src/services/video_service.py), [task_service.py](file:///E:/supoclip/backend/src/services/task_service.py): `source_title` + keywords enviados como `prompt`/`initial_prompt` ao Whisper para melhorar precisão fonética de nomes próprios; chave de cache separa `original` de `vertical`; folga de renderização `+15s` para evitar decepar conclusão da frase; fallback horizontal evita `30s`.
   - Imagem publicada: `ghcr.io/alexbuzatto/supoclip-backend:v1.1.8` (`+ :latest`, digest `sha256:cde359f3fc68456ad0c9454f2be8901a167b3ef0cbf3823165d61ffee603bad6`).
2. **ZapSender (`v3.8.36`):**
   - [VulcanoDemandService.ts](file:///e:/ZapSender/apps/api/src/services/video/VulcanoDemandService.ts) & [SupoClipIntegrationService.ts](file:///e:/ZapSender/apps/api/src/services/video/SupoClipIntegrationService.ts): suporte a `'contextual'`, `'CONTEXTUAL_ADAPTIVE'` e envio explícito de `source.title` em `createTask`.
   - [VulcanoStrategyIntelService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoStrategyIntelService.ts): teto `clampSeconds` ampliado para `480s`, `16:9_HORIZONTAL` força `'extended'` (`>= 150s`), vertical usa `'contextual'` por padrão e `LONG_AND_SHORTS` envia `dedicatedClipLength: 'extended'`.
   - [VulcanoComplianceAndCouncilService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoComplianceAndCouncilService.ts): removida recomendação fixa `<= 35s`; criados `extractGroundedProperNouns` e `auditFactualEntityGrounding` (evidência estrita sem `hookTitle`, checando títulos/legendas/comentário fixado de todas as redes contra alucinações como `"Sávio"` no lugar de `"Amaral"`), além da Regra #4 de fact-checking no auditor IA.
   - [VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts): adicionado `sourceDescription`, sanitização prévia de `hookTitle`, transcrição ampliada (`3500` chars) + entidades confirmadas no prompt do Copywriter, loop Pós-Copy com `strictEntityBlock`, `isHorizontalClipTooShort` (guarda anti-30s que refaz em `extended`), bloqueio de auto-downgrade para `18_30_ULTRA_RETENTION`/`short` no Diretor e checagem factual de `adjustedTitle`.

## Validação
- SupoClip (`E:\supoclip\backend` em container Linux): `165/165` passando em 11 suítes unitárias (`SUPOCLIP_PYTEST=0`), incluindo [test_horizontal_and_extended_clips.py](file:///E:/supoclip/backend/tests/unit/test_horizontal_and_extended_clips.py).
- ZapSender: `API_TSC=0 WEB_TSC=0` e `9/9` suítes Vitest (`72/72` testes passando, `VITEST_EXIT=0`), incluindo [vulcanoContextualDurationAndFactuality.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoContextualDurationAndFactuality.test.ts).


---

## Atualização `v3.8.37` (2026-12-15) — Agente Designer de Capas, Série `Parte 1/N` e Deduplicação na Esteira

1. **Regra de Série (`Parte 1/N`, `Parte 2/N`) + Anti-Duplicação na Esteira (`VulcanoAutonomousAgentService.ts`)**
   - `prepareSyncedTaskCandidates`: em modo `SEQUENTIAL_SERIES` com 2+ clipes, ordena cronologicamente por `startTime` e rotula automaticamente `Parte 1/N`, `Parte 2/N (Final)` direto nos cards da Esteira. Em modos de destaque (`TOP_HIGHLIGHTS`, `SINGLE_BEST`), deduplica títulos quase idênticos do mesmo vídeo via normalização PT-BR + similaridade Jaccard (`>= 0.78`), mantendo apenas o melhor destaque.
   - Reaproveitamento inteligente em `runAutonomousCycle`: quando já existe tarefa Shorts (`<= 75s`) concluída no SupoClip e a demanda não exige `16:9_HORIZONTAL` estrito, preserva o corte pronto em `9:16_VERTICAL` sem re-cortar.

2. **Agente Designer de Capas (`VulcanoThumbnailAgentService.ts`)**
   - Usa FFmpeg (extração de até 3 frames candidatos do MP4 real + escolha por nitidez/exposição via `sharp.stats()`) + overlay SVG compatível com Alpine `librsvg` (sem `<filter>`, fonte `DejaVu Sans`, selo `PARTE X/Y`, paleta do Brand Kit) + compressão JPEG garantindo `< 2 MB`.
   - Blinda o texto da capa com `VulcanoComplianceAndCouncilService.auditFactualEntityGrounding` contra nomes próprios alucinados.
   - Salva via `S3StorageService` (MinIO) ou `/uploads/thumbnails/` sem custo de API externa (modo padrão `FRAME_FAITHFUL`, com suporte opcional a `AI_ART_ENHANCED`).

3. **Upload Automático de Capa no YouTube (`omnichannelService.ts`)**
   - `PublishPostPayload` e agendamentos salvam/repassam `thumbnailUrl`.
   - `OmnichannelService.uploadYouTubeThumbnail` envia `POST https://www.googleapis.com/upload/youtube/v3/thumbnails/set?videoId=...&uploadType=media` em best-effort não-fatal ao finalizar `dispatchYouTubePost`, e `postUrl` passa a usar `https://www.youtube.com/watch?v=...` quando `isShorts === false`.

4. **API + Interface na Esteira (`video.ts` & `VulcanoAgentWarRoom.tsx`)**
   - Rota `POST /api/video/vulcano/clips/:clipId/regenerate-thumbnail`.
   - Cards da Esteira mostram formato real (`16:9` / `1:1` / `9:16`), selo `Capa Vulcano`, badge de série `Parte X/Y` e botão `Criar Capa` / `Regerar Capa`.

5. **Verificação**
   - `API_TSC=0`, `WEB_TSC=0`
   - `14/14` suítes Vitest (`120/120` testes passando), incluindo `vulcanoThumbnailAndSeriesQueue.test.ts`.


---

## Atualização `v3.8.38` (2026-12-15) — Varredura e Upgrade da Academia & Skills (9 Agentes / 36 Skills)

1. **Diagnóstico Corrigido**
   - `STRATEGIST`, `COMPLIANCE`, `DIRECTOR` (revisão executiva), `EDITOR` (pré-render no SupoClip) e o novo `DESIGNER` não recebiam as skills da Academia nos prompts de decisão.
   - Skills legadas (`editor_retention_duration_shorts` presa em `18–35s`, `scout_duration_sweet_spot` até `18 min`) contradiziam a estratégia híbrida (`20–90s` contextual e `2–6 min` em `16:9`) e não havia skills para fidelidade factual de nomes, emissoras restritas ou design de capas.
   - `runDirectorRetrospective` somava `existing.winCount + st.wins`, inflando `winRate` ao re-rodar com `force=true`.

2. **Melhorias Aplicadas (`VulcanoAgentAcademyService.ts`, `VulcanoStrategyIntelService.ts`, `VulcanoComplianceAndCouncilService.ts`, `VulcanoAutonomousAgentService.ts`)**
   - Expansão de **8 agentes / 24 skills** para **9 agentes / 36 skills (4 por agente)**, incluindo o **`DESIGNER`** (*Designer de Capas*) e atualização das skills antigas para duração contextual/híbrida, teto `85 min` do SupoClip e rigor factual de entidades.
   - **Wiring completo nos prompts reais**: `DIRECTOR`, `SCOUT`, `EDITOR` (pré-render + ranqueamento), `COPYWRITER`, `STRATEGIST`, `COMPLIANCE`, `COMMUNITY`, `PUBLISHER` e `DESIGNER` agora recebem suas Top-K skills + lições (`<= 1650 chars`, com exemplos positivos e negativos) e fecham o loop de telemetria em `VulcanoPostPerformance`.
   - `auditClipThreeSecondHook` passa a avaliar formato `16:9_HORIZONTAL` (`90–360s`, penalizando `<65s`), modo contextual vertical (`18–65s` / até `120s`) e detecta final abrupto de frase sem pontuação; `scoreScoutCandidateWithIntelligence` penaliza emissoras restritas (`-45`) e `>85 min` (`-35`).
   - `runDirectorRetrospective` recalculado de forma **100% idempotente** sobre todo `measuredPool` com buckets por formato (`Shorts 15–45s`, `Contextual 46–119s`, `Horizontal 16:9 2–6 min`) e exposição no painel (`VulcanoAgentAcademyPanel.tsx`) com selo `Ativo no Motor`, busca de skills, filtro por status e comparativo por formato.

3. **Verificação**
   - `API_TSC=0`, `WEB_TSC=0`
   - `14/14` suítes Vitest (`123/123` testes passando), incluindo [vulcanoAgentAcademy.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoAgentAcademy.test.ts).


---

## v3.8.39 — Modo Aceleração de Inscritos, 1º Comentário Automático YouTube & Telemetria de Conversão (2026-12-15)

1. **Publicação automática do 1º comentário no YouTube (`POST /youtube/v3/commentThreads?part=snippet`):**
   - `OmnichannelService.postYouTubeTopLevelComment` e `dispatchYouTubePost` / `publishPost` / `executeScheduledPost` agora enviam o `pinnedComment` gerado pelo Estrategista/Copywriter logo após o upload do vídeo (best-effort não-fatal).
2. **Telemetria de Inscritos & Taxa de Likes do Canal (`OmnichannelService` + `VulcanoStrategyIntelService`):**
   - `fetchYouTubeVideosEngagement` passou a consultar `channels?part=snippet,contentDetails,statistics&mine=true`, retornando `subscriberCount` e `channelTotalViews`.
   - `VulcanoStrategyIntelService.evaluateSubscriberGrowthMode` ativa `SUBSCRIBER_ACCELERATION` quando `subscriberConversionRatePct < 0.4` ou `likeRatePct < 2.0` (`>= 1.000` views) e injeta diretivas no Estrategista (`refreshLivingPlaybook`, `adviseDirectorOnCandidates`), Copywriter (`generateShortsCopyWithAI`) e seletor híbrido (`decideHybridVideoFormat` promove fontes narrativas `>= 6 min` para `16:9_HORIZONTAL` em demandas só YouTube, respeitando `MANUAL_STRICT`).
3. **Academia & UI (`VulcanoAgentAcademyService`, `/vulcano/academy`, `VulcanoAgentAcademyPanel.tsx`):**
   - Skills `copywriter_comment_velocity_question` e `strategist_comment_share_ratio` atualizadas para 1º comentário automático A-vs-B + convite à inscrição e clímax nos 20% finais (`>85%` retenção).
   - `computeEngagementScore` penaliza baixa taxa de likes (`< 1.5%` em `>= 300` views); `getAcademyDashboard` recebe telemetria ao vivo via rota e painel exibe banner **Modo Aceleração de Inscritos ATIVO**, conversão Views -> Inscritos e Taxa Média de Likes.
4. **Validação:** `vulcanoSubscriberGrowth.test.ts` + suítes determinísticas Vulcano.


---

## v3.8.40 — Auto-Correção de Copy & Auto-Expurgo de Vídeos Sem Correção (2026-12-15)

1. **Fim dos falsos positivos + Auto-Correção Determinística (`VulcanoComplianceAndCouncilService`):**
   - `COMMON_TITLE_PT_WORDS` ampliada com palavras editoriais comuns em PT-BR (`dica`, `enquete`, `bastidor`, `trolagem`, `episodio`, etc.) para impedir bloqueio falso de copy válida.
   - Adicionado `sanitizeUngroundedEntitiesInCopyPackage`: quando sobram entidades não ancoradas após revisão da IA, o sistema remove/substitui deterministicamente por termos neutros preservando créditos/links e reconstrói título seguro se necessário, revalidando como `APPROVED`.
2. **Auto-Expurgo Imediato de Vídeos Sem Correção (`VulcanoAutonomousAgentService`):**
   - `isIrreparableComplianceBlock` agora reconhece transcrição incompreensível/desconexa, falta de relação com a fonte e violações FIFA/direitos autorais sem desperdiçar rodadas do Copywriter.
   - Em caso de rejeição final irreparável no Compliance ou erro `BLOCKED_PERMANENT`, o agente aciona `purgeFailedVideoEverywhere` automaticamente (apagando task no SupoClip, MP4s locais e histórico) e nunca grava na aba de Falhas & Quarentena.
3. **Expansão `BLOCKED_PERMANENT` & Poda Automática (`VulcanoFailedQueueService`):**
   - `classifyFailureKind` passou a classificar rejeições do Compliance, transcrição incompreensível, entidades ausentes, `VIDEO_TOO_LONG` e violações de direitos autorais como `BLOCKED_PERMANENT`.
   - `ensureLoaded()` e `enforceRetentionAndDiskLimits()` podam automaticamente cards legados irrecuperáveis já salvos em `vulcano_failed_queue.json`.
4. **Validação:** `vulcanoAutoHealAndPurge.test.ts` + 18/18 suítes Vitest (`139/139` testes) e `tsc` OK.


---

## v3.8.41 — Duração Real na Fila, Completude Narrativa, Modo Arquivo Histórico Sem Legendas & Regras Diretor (2026-12-16)

1. **Fim do `30s` estático em `Concluídas` / `Em Produção` (`VulcanoAutonomousAgentService.getConsolidatedQueueTasks` + `VulcanoTaskListClean.tsx`):**
   - `getConsolidatedQueueTasks` agora resolve `durationSeconds` real via `demand.publishedHistory`, `VulcanoPostPerformance` e `pipelineHistory` antes de fallback (`0` quando indisponível e `Em corte` durante `RENDERING`, sem mentir `30s`).
2. **Completude Narrativa 9:16 & Guarda contra Cortes Curtos (`VulcanoAutonomousAgentService`):**
   - `computeCompositeClipScore` aplica `+6` de bônus para arcos completos (`45s–120s`) e `-8` em fragmentos rasos (`< 35s`) quando a fonte tem `>= 5 min`.
   - Adicionada guarda `verticalShortRetryDone`: se todos os clipes vierem `< 35s` em vídeo longo (sem pedido `short`/`18_30`), deleta a tarefa curta e refaz com `clip_length: 'long'` (`60s–120s`).
3. **Modo Arquivo Histórico Sem Legendas (`detectNoisyOrMissingTranscript` + `applyTaskSettings`):**
   - Áudio antigo/ruidoso/ininteligível ou ausente desativa legendas queimadas no SupoClip (`addSubtitles: false, applyToExistingClips: true`) e ancora Copywriter, Compliance e Diretor exclusivamente no título/descrição da fonte.
4. **Regras Atualizadas do Diretor & Fila de Falhas (`VulcanoAutonomousAgentService` + `VulcanoFailedQueueService`):**
   - `reviewAndApprovePackageAsDirector` proíbe falsos bloqueios por Shorts `61s–180s`, `16:9` `90s–179s`, conflito de formato consigo mesmo ou ASR ruidoso em Arquivo Histórico; recusas genuínas disparam `purgeFailedVideoEverywhere`.
   - Corrigido falso match de `TIKTOK_PUBLISH_ERROR` em erros `MINING`, expandido `BLOCKED_PERMANENT` e adicionada deduplicação por demanda para `VIDEO_METADATA_UNAVAILABLE` / `TIMEOUT`.
5. **Validação:** `vulcanoArchiveAndDuration.test.ts` + 19/19 suítes Vitest (`144/144` testes) e `tsc` OK.


---

## v3.8.42 — Ordem Cronológica das Abas do Vulcano & Clareza na Prévia/Aprovação (2026-12-16)

1. **Ordem Cronológica do Fluxo (`VulcanoAgentWarRoom.tsx`):**
   - Aba inicial alterada de `pipeline` (`Esteira de Cortes`) para `tasks` (`2. Produção & Fila`), exibindo imediatamente cotas diárias, buffer por demanda, `Em Produção`, `Na Fila`, `Agendados` e `Concluídas`.
   - Navegação principal reorganizada por etapa até publicação (`1. Demandas` → `2. Produção & Fila` → `3. Prévia & Aprovação` → `4. Falhas`) seguida de divisor sutil e módulos de monitoramento/manutenção (`Escritório 3D`, `Central Tática HUD`, `Academia & Skills`, `Faxina de Armazenamento`).
2. **Estado Informativo na Prévia & Aprovação (`pipeline.length === 0`):**
   - Renomeação da aba/KPI para `Prévia & Aprovação` deixando claro que lista apenas cortes já renderizados pelo SupoClip para revisão manual ou estoque de buffer (e no Piloto Automático os aprovados seguem direto para `Agendados`/`Concluídas`).
   - Empty state agora exibe badge ao vivo quando há vídeos renderizando no SupoClip (`activeWorkersCount > 0`) e oferece atalho direto `Abrir 2. Produção & Fila` ao lado de `Disparar Varredura Agora`.
3. **Validação:** `WEB_TSC=0`, `API_TSC=0`.


---

## v3.8.43 — Isolamento Real Canal × Demanda, Cota Por Conta & Trava Sequencial no Scheduler (2026-12-18)

1. **Separação Real Canal (`accountId`) × Demanda (`demandId`) em `VulcanoDemandService`:**
   - `getEffectiveDailyLimit(demand)` impõe teto efetivo diário de `1` parte/dia para `SEQUENTIAL_SERIES` já na camada de elegibilidade/scheduler, liberando imediatamente as demais cotas do canal para outras demandas ativas.
   - `getTodayPostsCountForAccount`, `getLatestPublishedMsForAccount` e `evaluateDemandChannelEligibility` contabilizam a cota e o `minIntervalHours` por par **(Demanda × `accountId`)**, permitindo múltiplos canais distintos do YouTube sem interferência mútua e impedindo que falhas/atrasos no TikTok (ou YouTube) travem a entrega da outra rede na mesma demanda.
2. **Pré-filtragem por Cota Real do Canal no Scheduler & Watchdog (`vulcanoAutonomousScheduler.ts` + `VulcanoAutonomousAgentService.ts`):**
   - `getNextSchedulableDemands` e `diagnoseDemandSchedulability` agora cruzam `channelQuotas` ao vivo (reportando `CHANNEL_QUOTA_EXHAUSTED` / `NO_CONNECTED_CHANNEL`) para pular demandas com canais já esgotados hoje e priorizar demandas com cota livre.
   - `publishToPlatforms`, promoção de buffer e `triggerParallelCycles` passaram a consultar `getChannelQuotas` antes de decidir bloqueio de cota diária.
3. **Validação:** `API_TSC=0`, `WEB_TSC=0` e 22/22 suítes determinísticas Vitest (`168/168` testes, incluindo `vulcanoDemandChannelQuotas.test.ts`).


---

## v3.8.44 — Sub-abas Ativas/Encerradas, Encerramento por Prazo Fixo & Reativação Anti-Duplicação (2026-12-18)

1. **Encerramento Automático por Prazo Fixo (Opção 1):**
   - `GET /api/video/demands` (`routes/video.ts`) e `vulcanoAutonomousScheduler.ts` agora sempre executam `VulcanoDemandService.syncExpiredCampaigns()`, mesmo com o Curador Editorial desligado.
   - Demandas com `campaignDurationDays > 0` saem automaticamente de ativas e viram `COMPLETED` (**Encerradas**) ao final do prazo; demandas com `campaignDurationDays === 0` (contínuas) seguem rodando sem parar.
2. **Garantia Anti-Duplicação na Reativação (`VulcanoAutonomousAgentService.syncDemandPublishedHistoryIntoRegistry`):**
   - Ao reativar uma demanda via `PUT /api/video/demands/:id`, o histórico persistente (`publishedHistory`) é imediatamente re-indexado no registro anti-duplicação em memória antes de despertar o scheduler.
3. **Sub-abas na Tela `1. Demandas` (`VulcanoAgentWarRoom.tsx`):**
   - Separadas as visualizações `Ativas & Pausadas (N)` e `Encerradas (M)` (contador da aba principal agora exibe `N`).
   - Cards em **Encerradas** exibem aviso de histórico anti-duplicação preservado, alerta sobre URLs manuais fixas já usadas e botão direto **`Reativar`** (que abre novo ciclo e move a demanda de volta para `Ativas & Pausadas`).
4. **Validação:** `22/22` suítes Vitest (`168/168` testes) e `API_TSC=0` / `WEB_TSC=0`.


---

## v3.8.45 — Recuperação Automática Pós-Queda de Energia/Internet e Retry de Agendamentos (2026-12-19)

1. **Política de Retry Transitório (`apps/api/src/services/omnichannel/scheduledRetryPolicy.ts`):**
   - Classificador `isTransientPublishError` separando erros transitórios (sem internet, `ENOTFOUND`, `ECONNRESET`, `ETIMEDOUT`, `fetch failed`, `429`, `5xx`) de permanentes (`invalid_grant`, `401`/`403`/`404`, `quotaExceeded`).
   - Até `6` tentativas com backoff progressivo (`2m, 5m, 10m, 20m, 30m, 45m`), preservando metadados (`accountId`, `accountName`, `title`, `isShorts`, `thumbnailUrl`, `pinnedComment`) em `resultsJson` sem precisar de migration no Prisma.
2. **Recuperação no Worker (`omnichannelScheduleWorker.ts`) e no Despacho (`omnichannelService.ts`):**
   - `recoverStuckPublishingPosts`: destrava posts presos em `PUBLISHING` (> 10 min após queda/restart) de volta para `SCHEDULED`.
   - `recoverTransientFailedTodayPosts`: reagenda automaticamente posts de hoje (`America/Sao_Paulo`) que viraram `FAILED` por erro transitório de rede/DNS/timeout (com bypass de backoff no boot).
   - `executeScheduledPost` e o `catch` do worker agora mantêm `SCHEDULED` em falhas transitórias (inclusive recorrências, sem pular o dia) e só marcam `FAILED` + `revokeFailedPublication` em erro permanente ou após esgotar retries.
   - Delay inicial do `startOmnichannelScheduler` ampliado de `3s` para `15s` para aguardar estabilização de rede/DNS/Postgres após queda de energia.
3. **Recuperação de `CUSTOM_TIME` Perdido Hoje (`VulcanoAutonomousAgentService.ts`):**
   - Se `scheduleMode === 'CUSTOM_TIME'`, o horário programado de hoje já passou (`> 12h` até o próximo slot amanhã) e a conta ainda está `0/limite` hoje, publica imediatamente para não perder o dia.
4. **Validação:** `omnichannelScheduleRecovery.test.ts` (6/6), `vulcanoQueueAndSync.test.ts` (12/12) e `API_TSC=0` / `WEB_TSC=0`. (Observação: fora da janela diurna, `vulcanoMultiChannelPublisher.test.ts` dispara imediato às 21h+ por causa dos picos de hoje já passados, e `vulcanoSupoClipPolling.test.ts` teve jitter 9 vs 10.)


---

## v3.8.46 + SupoClip v1.1.9 — Centro de Comando do Diretor Vulcano, Loop Executivo OODA & Correções Definitivas (2026-12-21)

1. **Centro de Comando & Loop Executivo OODA (`VulcanoCommandCenterService.ts` + `VulcanoDirectorLoopService.ts`):**
   - Estado unificado dos agentes (`AgentStateRecord`), incidentes operacionais (`OperationalIncidentRecord`) e ordens do Diretor (`DirectorOrderRecord`) persistidos e integrados em todo o pipeline (`VulcanoAutonomousAgentService`, `VulcanoFailedQueueService`, `SupoClipIntegrationService`, `omnichannelService`, `omnichannelScheduleWorker`, `vulcanoAutonomousScheduler`, `vulcanoTelegramBotService`).
   - Ciclo executivo OODA autônomo do Diretor Vulcano para observar gargalos, diagnosticar incidentes, emitir ordens corretivas e auditar execução contínua.
   - Novas rotas autenticadas em `apps/api/src/routes/video.ts`: `GET /api/video/vulcano/dossier` e `POST /api/video/vulcano/director-loop/run`.

2. **Painel Dossiê Executivo na War Room (`VulcanoAgentWarRoom.tsx`):**
   - Novo painel de Centro de Comando do Diretor exibindo o dossiê ao vivo (estados dos agentes, incidentes ativos, ordens recentes) e botão para disparo manual do Loop OODA.

3. **Correções de Cotas, Faxineiro, Recuperação & Roteamento LLM (`ZapSender v3.8.46`):**
   - Correções estruturais em cotas por canal/demanda (`VulcanoDemandService`), varredura do Faxineiro e propriedade de tarefas no SupoClip (`evaluateSupoClipTaskOwnership`), polling com refresh de UUID de clipes (`getClipsForTask`), e recuperação de agendamentos (`omnichannelScheduleWorker` / `omnichannelService`).
   - Blindagem do roteamento LLM no `SupoClipIntegrationService`: tanto **FreeLLMAPI** (`ollama:auto` + `OLLAMA_BASE_URL` FreeLLMAPI) quanto **OpenAI padrão** (`ollama:<model>` + `OLLAMA_BASE_URL: https://api.openai.com/v1`) agora roteiam via `OllamaModel` (`OLLAMA_API_KEY`), imunes à variável `OPENAI_BASE_URL` do container em produção (eliminando HTTP 401 com chave `sk-...`).

4. **Correções no Backend do SupoClip (`v1.1.9` em `E:\supoclip\backend`):**
   - `task_repository.py` & `tasks.py`: exposição de `source_metadata` e `source_duration_seconds` na listagem `GET /tasks/` para validação de ownership pelo Faxineiro.
   - `clip_service.py`: respeito integral às flags `add_subtitles`, `apply_to_existing` / `apply_to_existing_clips`, campos de fonte no topo e preservação de `caption_template` em `POST /tasks/{task_id}/settings`.
   - `video_service.py`: heartbeat periódico de progresso durante renderização/processamento longo evitando falsos timeouts no polling.

5. **Validação:**
   - ZapSender: `API_TSC=0`, `WEB_TSC=0`, `28/28` suítes Vitest determinísticas (`213/213` testes passando, incluindo `vulcanoCommandCenterAndDirectorLoop.test.ts` e `vulcanoPipelineIntegrity.test.ts`).
   - SupoClip: `PY_COMPILE=0` nos 4 módulos Python modificados.


---

## v3.8.48 — Perfil Editorial por Canal & Isolamento Total do Agente Curador (2026-12-21)

1. **Correção do vazamento cruzado entre canais (bug "Ademir da Guia no Alex TikTok"):**
   - `VulcanoEditorialCuratorService.proposeNextTheme` agora filtra `openRequests` estritamente por `demandId` do canal (ou `platform === profile.platform` quando sem `demandId`).
   - `bestPerformingTitles` filtra `performances` estritamente por `platform === normalizedPlatform`.
   - `matchingDemands` só casa demandas sem `targetAccountIds` quando `platforms` contém explicitamente a plataforma do canal.
   - Removido o fallback `|| profiles[0]` em `monitorDemandsAndCurate` (`nearingDemands` e `newlyCompleted`) e travado o reaproveitamento de propostas `PENDING` por `accountId` + `channelScope`.

2. **Validação atômica da resposta da IA (fim das propostas "Frankenstein"):**
   - Se o título devolvido pela IA for inválido (`< 4` chars), repetir tema recente do canal ou conflitar com a categoria travada (`editorialConfig.category`), o pacote inteiro da IA (`título + keywords + briefing + rationale + category`) é descartado e o fallback 100% coerente é mantido.

3. **Perfil Editorial Persistente por Canal (`ChannelEditorialConfig`):**
   - Persistido em `channelConfigs` no `vulcano_editorial_curator.json` com `customNiche`, `category`, `defaultFormat`, `defaultSliceMode`, `defaultPostsPerDay`, `defaultMinDurationMinutes`, `defaultMaxDurationMinutes`, `targetShortsDurationRange` e `editorialGuidelines`.
   - Defaults inteligentes por rede (`getPlatformEditorialDefaults`): `TIKTOK/INSTAGRAM/KWAI` (`9:16`, `4/dia`, `5–25 min`, `30_45_NARRATIVE`), `YOUTUBE` (`9:16`, `3/dia`, `8–30 min`, `CONTEXTUAL_ADAPTIVE`).
   - `applyProposalToDemands` agora trava `platforms: [proposalPlatform]` e `targetAccountIds: [proposal.accountId]` e aplica os defaults/diretrizes do canal.
   - API (`routes/video.ts`): `GET /vulcano/curator` expõe `channelConfigs`; `PATCH /vulcano/curator/channels/:accountId` aceita `modePreference` e/ou `editorialConfig`.
   - UI (`VulcanoAgentWarRoom.tsx`): badges de formato/fatiamento/cadência por canal, editor inline **"Perfil Editorial"** em cada card e metadados extras nos cards de proposta.

4. **Validação:**
   - `vulcanoCuratorAndCompliance.test.ts`: `19/19` passando (4 novos testes cobrindo isolamento, rejeição atômica, remoção de `profiles[0]` e aplicação estrita do Perfil Editorial).
   - `API_TSC=0`, `WEB_TSC=0`.


---

## v3.8.49 — Curador Inteligente por Canal, Auto-Formato IA (Longo + Série de Shorts), Toggle Individual & Melhorar com IA (2026-12-22)

1. **Auto-Formato Inteligente conectado ao Estrategista (`VulcanoEditorialCuratorService.ts`):**
   - `formatIsAuto`, `sliceModeIsAuto`, `postsPerDayIsAuto` e `durationIsAuto` expostos em `effectiveDefaults`; `'AUTO'` / `''` remove a trava manual e entrega a decisão à IA.
   - Em `proposeNextTheme`, o prompt sinaliza explicitamente quais parâmetros estão em `AUTO` vs `TRAVADO PELO USUÁRIO` e solicita `recommendedFormat`, `recommendedSliceMode`, `recommendedPostsPerDay`, `recommendedMinDurationMinutes`, `recommendedMaxDurationMinutes` e `recommendedShortsDurationRange` — priorizando `16:9_HORIZONTAL` + `LONG_AND_SHORTS` (ou `SEQUENTIAL_SERIES`) para temas narrativos no YouTube e `9:16_VERTICAL` dinâmico para TikTok/Instagram/Kwai.
   - Travas manuais do usuário sempre vencem a recomendação da IA.

2. **Botão Liga/Desliga Individual por Canal (sem apagar o Perfil Editorial):**
   - Adicionado `enabled?: boolean` em `ChannelEditorialConfig` e `curatorEnabled` em `ChannelEditorialProfile`.
   - Novos helpers `isChannelCuratorEnabled()` e suporte a `channelEnabled` em `PATCH /api/video/vulcano/curator/channels/:accountId`.
   - Pausar um canal preserva `classificationMode`, nicho, categoria e diretriz editorial intactos.

3. **Botão `Melhorar com IA` (100% via `SmartAIRouterService` / `VULCANO_BRAIN`):**
   - Novo método `enhanceChannelEditorialProfile()` e rota `POST /api/video/vulcano/curator/channels/:accountId/enhance`.
   - Transforma ideias soltas do usuário em `improvedNiche`, `suggestedCategory` e `improvedGuidelines` operacionais sob medida para a plataforma do canal, usando exclusivamente os provedores cadastrados pelo usuário (com fallback determinístico seguro).

4. **UI Inteligente no War Room (`VulcanoAgentWarRoom.tsx`):**
   - Toggle `🟢 Ativo` / `⏸️ Pausado` por canal independente do Curador Global.
   - Badges `Auto (IA)` quando parâmetros técnicos estão em automático.
   - Editor inline guiado pelo modo (`AUTO` / `SPECIFIC_NICHE` / `GENERIC_VIRAL`), botão `✨ Melhorar com IA` ao lado da Diretriz editorial e seção expansível `Estratégia técnica: Auto (IA Estrategista)` com primeira opção `Auto (IA decide: Shorts / 16:9 / Série)`.

5. **Bump de versão & Validação:**
   - `apps/api/src/config/version.ts` e `apps/web/src/config/version.ts` atualizados para `3.8.49`.
   - `vulcanoCuratorAndCompliance.test.ts`: `22/22` passando (`VITEST_CURATOR=0`).
   - `API_TSC=0`, `WEB_TSC=0`.


---

## v3.8.50 — Filtro Histórico Anti-Tragédia, Diagnóstico por Termo & Desbloqueio de Falso `OAUTH_OR_PUBLISH_FAILURE` (2026-12-22)

1. **Causa real identificada no Centro de Comando:**
   - Demanda `Maradona`: `analisados=56, copyright=0, duração=7, segurança=49` — o filtro `BASE_TRAGEDY_BLOCK_TERMS` barrava termos biográficos (`morte`, `morreu`, `falecimento`, `luto`) mesmo em demandas nichadas esportivas/históricas.
   - `AUTH_OR_TOKEN_ERROR: 2` mantinha o alerta `OAUTH_OR_PUBLISH_FAILURE` travando o diagnóstico por 24h mesmo após reconexão ou quando a conta não fazia parte das demandas ativas.

2. **Correções implementadas:**
   - **`VulcanoAutonomousAgentService.ts` & `VulcanoComplianceAndCouncilService.ts`:**
     - Termos separados em `SEVERE_TRAGEDY_BLOCK_TERMS` (crimes/violência extrema) e `BIOGRAPHICAL_MOURNING_BLOCK_TERMS` (`morte`, `morreu`, `velório`, `falecimento`, `luto`).
     - Novo `safetyMode: 'FULL' | 'SEVERE_ONLY'` (`'SEVERE_ONLY'` em demandas nichadas, `'FULL'` em `GENERIC_VIRAL`), mantendo `customBlockedTopics` sempre respeitados.
     - Mensagem de erro do Scout agora exibe os top 3 termos que bloquearam: `segurança=49 [morte:38, luto:11]`.
   - **`VulcanoCommandCenterService.ts` & `routes/omnichannel.ts`:**
     - Novo `clearResolvedAuthIncidents({ accountId, platform })` acionado automaticamente quando `testAccountConnection` retorna sucesso, restaurando `PUBLISHER` para `HEALTHY` quando não restam erros severos.
   - **`VulcanoDirectorLoopService.ts`:**
     - `diagnose()` ignora incidentes OAuth já superados por `PUBLISHER.lastSuccessAt` posterior ou pertencentes a plataformas sem nenhuma demanda ativa.
   - **`apps/api/src/config/version.ts` & `apps/web/src/config/version.ts`:** bump para `3.8.50`.

3. **Validação:**
   - `vulcanoChannelAutonomy.test.ts` + `vulcanoCommandCenterAndDirectorLoop.test.ts` + `vulcanoCuratorAndCompliance.test.ts`: `3/3` arquivos, `47/47` testes passando (`VITEST_V3850=0`).
   - `API_TSC=0`, `WEB_TSC=0`.


---

## v3.8.51 — Isolamento Total por Rede no Diretor, Anti-Saturação & Backoff Progressivo (2026-12-23)

1. **Isolamento real entre redes no Centro de Comando & Loop do Diretor (`VulcanoDirectorLoopService.ts` + `VulcanoAutonomousAgentService.ts`):**
   - `observeOmnichannelPosts()` coleta `failedPlatforms24h` e `publishedPlatforms24h` via `omnichannelPost.findMany` para não tratar falha de uma rede como parada geral de todas as outras.
   - `diagnose()` agora filtra `hasOAuthOrPublishFailedQueue`, `dbPublishFailures` e `publisherDegraded` por `activeDemandPlatforms`, ignorando `DEGRADED` residual sem incidentes OAuth/Publish ativos.
   - **Regra multi-rede:** se apenas 1 rede ativa (ex.: `TIKTOK`) tem erro OAuth enquanto outra rede ativa (`YOUTUBE`) está saudável em OAuth e enfrenta `SUPOCLIP_DEGRADED` / `SCOUT_STARVATION`, o Diretor prioriza o gargalo recuperável (disparando auto-recovery!) e informa explicitamente `(Isolado: [TIKTOK] com falha OAuth/publicação — demais redes operam de forma independente.)`.
   - Incidentes `BUFFER_PROMOTION_FAILED`, `PUBLISH_CYCLE_FAILED` e `AUTH_OR_TOKEN_ERROR` passaram a registrar `platform` (inferida de `demand.platforms`/`targetPlatforms` ou da mensagem de erro).

2. **Anti-saturação do ring buffer (`VulcanoCommandCenterService.ts`):**
   - `recordOperationalIncident()` deduplica ocorrências idênticas nos últimos 10 min (`agent + code + message + demandId + platform`), incrementando `metadata.occurrences` em vez de consumir todos os 250 slots.

3. **Backoff progressivo por demanda (`vulcanoAutonomousScheduler.ts`):**
   - Adicionado `demandConsecutiveFailures` + `computeProgressiveMiningCooldownMs()` (`5 min → 15 min → 30 min → 60 min`), evitando que 1 demanda em loop de `MINING_ERROR` rode a cada 5 min e atrapalhe as demais demandas/redes.

4. **Bump de versão & Validação:**
   - `apps/api/src/config/version.ts` e `apps/web/src/config/version.ts` atualizados para `3.8.51`.
   - `vulcanoCommandCenterAndDirectorLoop.test.ts` + `vulcanoCuratorAndCompliance.test.ts` + `vulcanoChannelAutonomy.test.ts`: `3/3` arquivos, `49/49` testes passando (`VITEST_V3851=0`).
   - `API_TSC=0`, `WEB_TSC=0`.


---

## v3.8.52 — Conclusão por Dias Efetivamente Publicados, Proteção de Séries, Anti-Auto-Bloqueio & Stack SupoClip Anti-`MISCONF` (2026-12-23)

1. **Causa raiz confirmada nos logs de produção:**
   - `supoclip_redis` entrou em `MISCONF` (disco/snapshot RDB), gerando `HTTP 500` em toda tarefa nova.
   - Durante a queda do Redis, `isCampaignCompleted()` continuou contando **dias corridos do calendário**, encerrando demandas com 0 posts ou séries incompletas.
   - Demanda `Maradona` tinha `maradona` dentro de `blockedTopics`, causando `segurança=50 [maradona:50]`.

2. **Correções implementadas:**
   - **`VulcanoDemandService.ts`:**
     - Novos helpers `getCampaignPublishedDaysCount(demand)` (dias distintos `YYYY-MM-DD` em `America/Sao_Paulo` desde `campaignStartDate`, usando timestamp para não contar posts antigos no mesmo dia da reativação) e `hasIncompleteSequentialSeries(demand)` (detecta `Parte X/Y` com `X < Y`).
     - `isCampaignCompleted()` agora só encerra quando `publishedDays >= campaignDurationDays` **e** não há série sequencial incompleta.
     - `getDemandsNearingCompletion()` e `syncExpiredCampaigns()` alinhados à mesma métrica real.
     - Novo `sanitizeBlockedTopicsForDemand(blockedTopics, nicheTitle)` aplicado em `getDemands()`, `createDemand()` e `updateDemand()`, impedindo auto-bloqueio (ex.: `maradona` em `Maradona`).
   - **`VulcanoAutonomousAgentService.ts`:** camada defensiva dupla em `scoutVideo()` removendo `primarySubject` / `coreAnchorTokens` da checagem de `blockedTopics`.
   - **`portainer-stack-supoclip.yml` (local, não commitado por conter segredos):** atualizado para `supoclip-backend:v1.1.9` e `supoclip_redis` com `--save "" --stop-writes-on-bgsave-error no`.
   - **`apps/api/src/config/version.ts` & `apps/web/src/config/version.ts`:** bump para `3.8.52`.

3. **Validação:**
   - `vulcanoCuratorAndCompliance.test.ts` (`23/23`), `vulcanoAutonomousScheduler.test.ts` (`5/5`), `vulcanoCommandCenterAndDirectorLoop.test.ts` (`12/12`), `vulcanoChannelAutonomy.test.ts` (`15/15`) — **`55/55` testes passando**.
   - `API_TSC=0`, `WEB_TSC=0`.


---

## v3.8.53 — Reformulação do Modal de Demandas, Otimizador de Busca IA & Duração Unificada (2026-12-23)

1. **Conflitos e redundâncias eliminados no cadastro/edição de demandas (`VulcanoAgentWarRoom.tsx`):**
   - Modal reorganizado em **4 blocos em ordem lógica**:
     1. *Assunto, Fonte & Diretriz Editorial* (`Nome da Demanda` e `Categoria` agora vêm no topo antes do `Briefing`, com seletor exclusivo `Buscar no YouTube` vs `Links Específicos`, aviso em tempo real para títulos longos/perguntas e alerta para `blockedTopics` conflitantes com o tema).
     2. *Onde Publicar (Canais & Plataformas unificados)*: marcar canais conectados sincroniza automaticamente `platforms`, evitando conflito entre conta selecionada e rede marcada.
     3. *Cadência, Campanha & Estoque*: `Posts/Dia`, `Duração da Campanha` (contando dias efetivamente publicados), `Orquestração`, `Intervalo Mínimo` e `Buffer VPS`.
     4. *Autonomia do Diretor, Corte & Estilo*: no modo `Vulcano Livre`, os ajustes finos ficam recolhidos em **"Personalizar corte & estilo"**; no modo expandido/manual há **um único controle de duração** (Estrategista + SupoClip sincronizados), trazendo **`CONTEXTUAL_ADAPTIVE`** como padrão e **`Formato Automático (IA)`** (`formatIsAuto`).

2. **Otimizador de Palavras-chave de Busca com IA (`routes/video.ts` + `VulcanoAgentWarRoom.tsx`):**
   - Novo endpoint `POST /api/video/vulcano/optimize-search-keywords` roteado 100% via `SmartAIRouterService` (`task: 'VULCANO_BRAIN'`) usando os provedores já cadastrados, com fallback determinístico caso dê timeout/erro.
   - Botão **`Otimizar Busca com IA`** gera 4–6 termos curtos (2–4 palavras) voltados a podcasts, entrevistas e análises sem copyright.
   - `POST /api/video/vulcano/generate-briefing` enriquecido com `format`, `sliceMode` e `targetShortsDurationRange`.

3. **Backend (`VulcanoDemandService.ts` + `VulcanoAutonomousAgentService.ts`):**
   - Adicionado `formatIsAuto?: boolean` em `VideoDemandRule` e respeitado na estação `supoclip`.
   - Novo helper `mapDurationRangeToSupoClipPreset(range, format)` sincronizando `createDemand`, `updateDemand` e `getDemands` (suportando todos os 6 presets `'auto' | 'contextual' | 'short' | 'medium' | 'long' | 'extended'`, padrão `CONTEXTUAL_ADAPTIVE`).
   - Expandido `SUBJECT_GENERIC_STOPWORDS` com interrogativas/preenchedoras PT-BR (`porque`, `nunca`, `cita`, `motivo`, etc.) para títulos longos como `"Porque. ZICO NUNCA CITA ZÉ ROBERTO WRIGHT?"` ancorarem em `zico`, `roberto`, `wright`.

4. **Validação:**
   - Commit `1ca4ff5`, tag `v3.8.53` enviada para `origin/main`.
   - `4/4` suítes Vitest (`56/56` testes), `API_TSC=0`, `WEB_TSC=0`.


---

## SupoClip v1.1.10 — Anti-Bot YouTube 100% Gratuito & Automático (PO Token + IPv4 + Rotação de Clientes + Cookies Opcionais) (2026-12-23)

1. **Diagnóstico:**
   - Em produção (`srv-riquest`), o Redis `MISCONF` foi resolvido e tarefas de 36 min concluíram transcrição normalmente (`0b99a115`).
   - O erro `Failed to download video` da tarefa `#f9b3b68a` (`6ZzmtwcuMAk`) era `Sign in to confirm you're not a bot` do `yt-dlp`.
   - O backend já incluía `deno` e `bgutil-ytdlp-pot-provider==2.0.2` instalados, mas só acionava o PO Token quando havia proxy pago (`YOUTUBE_PROXY_URL`).

2. **Correções (`E:\supoclip\backend`, commit local + tag `v1.1.10`):**
   - [config.py](file:///E:/supoclip/backend/src/config.py): adicionados `YOUTUBE_COOKIES_FILE` e `YOUTUBE_COOKIES_B64` (opcionais).
   - [youtube_utils.py](file:///E:/supoclip/backend/src/youtube_utils.py): novos helpers `resolve_youtube_cookiefile` e `apply_direct_ytdlp_anti_bot_options` aplicando `source_address: "0.0.0.0"` (IPv4), `js_runtimes: {"deno": {}}`, `youtubepot-bgutilhttp` (`YOUTUBE_POT_PROVIDER_URL`) sem exigir proxy pago, rotação automática de `player_client` (`default` → `["tv", "mweb", "web"]` → `["android_vr", "tv_embedded", "mweb"]`) e cookies opcionais; pré-consulta `video_info == None` deixa de abortar antes dos retries.
   - [transcription.py](file:///E:/supoclip/backend/src/media/transcription.py): fallback de legendas YouTube também aplica `apply_direct_ytdlp_anti_bot_options`.
   - Teste unitário: [test_youtube_direct_antibot.py](file:///E:/supoclip/backend/tests/unit/test_youtube_direct_antibot.py).

3. **Stacks locais sincronizadas (não commitadas):**
   - [portainer-stack-supoclip.yml](file:///e:/ZapSender/portainer-stack-supoclip.yml) e [portainer-stack-riquest.yml](file:///E:/supoclip/portainer-stack-riquest.yml) atualizadas para `supoclip-backend:v1.1.10` + serviço `supoclip_pot_provider` (`brainicism/bgutil-ytdlp-pot-provider:2.0.2`) + `YOUTUBE_POT_PROVIDER_URL=http://supoclip_zapsender_supoclip_pot_provider:4416`.


---

## v3.8.54 — Progresso Real do SupoClip na Fila & Botão Retentar Todos para Falhas MINING (2026-12-23)

1. **Causa do `25%` fixo em `Em Produção`:**
   - `GET /tasks/` no SupoClip não retorna `progress` nem `progress_message` — apenas `GET /tasks/{id}`.
   - [VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts): `getConsolidatedQueueTasks` agora consulta `SupoClipIntegrationService.getTaskStatus(tId)` em paralelo (até 8 tarefas ativas, timeout de 3.5s) para exibir porcentagem e etapa reais, ignorando tarefas já finalizadas/falhadas.
   - [VulcanoTaskListClean.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoTaskListClean.tsx): remove fallback fixo `|| 25` na barra e renderiza `0%` corretamente com `typeof clip.renderProgress === 'number'`.

2. **Botão `Retentar Todos` corrigido:**
   - Anteriormente `retryAllFailedItems` filtrava `.filter(i => !i.mediaCleaned)` e ignorava todos os itens `MINING` sem MP4 em disco.
   - Agora republica itens com MP4 preservado (`withMedia`) e, para itens sem MP4 (`withoutMedia`), limpa os cards da fila, deduplica por demanda (até 5 demandas distintas), limpa cooldowns e dispara 1 ciclo limpo (`runAutonomousCycle`) por demanda em background.
   - [VulcanoAgentWarRoom.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoAgentWarRoom.tsx): toast detalha publicados, falhas limpas e demandas reenviadas para novo corte.

3. **Validação:**
   - `4/4` suítes Vitest (`57/57` testes passando), `API_TSC=0`, `WEB_TSC=0`.


---

## v3.8.55 — Limite Diário Configurável por Canal em Conexões (2026-12-23)

1. **Backend:**
   - [VulcanoDemandService.ts](file:///e:/ZapSender/apps/api/src/services/video/VulcanoDemandService.ts): `getChannelQuotas` valida `credentialsJson.dailyLimit` numérico finito (clamp `1..100`) antes de usar o padrão por rede (`YOUTUBE: 3`, `TIKTOK: 4`, `INSTAGRAM: 3`).
   - [omnichannel.ts](file:///e:/ZapSender/apps/api/src/routes/omnichannel.ts): `PATCH /accounts/:id` faz merge seguro de `credentialsJson` preservando tokens existentes e aceita `dailyLimit` tanto dentro de `credentialsJson` quanto no topo do payload (clamp `1..100`).

2. **Frontend:**
   - [omnichannel/page.tsx](file:///e:/ZapSender/apps/web/src/app/(dashboard)/omnichannel/page.tsx): adicionado campo **Limite Diário de Publicações do Canal (Vídeos/Dia)** com presets (`3`, `5`, `10`, `20` para YouTube; `3`, `5`, `8`, `12` para demais redes) e explicação da cota de 10.000 unidades/dia da YouTube Data API v3 (`~1.600`/upload).

3. **Validação:**
   - `4/4` suítes Vitest (`58/58` testes passando), `API_TSC=0`, `WEB_TSC=0`.

---

## 2026-12-26 — Pacote de Resgate Completo + Legenda Inteligente por Idioma (`SupoClip v1.1.11` + `ZapSender v3.8.57`)

- **origem:** Antigravity
- **tags:** `[zapsender, supoclip, vulcano, legendas, whisper, shorts, release]`

### 1. SupoClip `v1.1.11` (commit local `16bc7ca`, tag `v1.1.11`)
- **Legenda inteligente por idioma (`src/media/subtitle_language.py`):**
  - Áudio em Português (`pt`/`pt-BR` detectado por código ou heurística lexical) → desativa legendas queimadas (`add_subtitles = False`), vídeo sai limpo e renderização mais rápida.
  - Áudio em idioma estrangeiro (`es`, `en`, `fr`, etc. — inclusive corrige transcrições antigas/cache forçadas como `pt`) → traduz os trechos do corte para `pt-BR` via LLM preservando `[start, end]` e queima legendas traduzidas.
  - Novas envs nos stacks (`portainer-stack-supoclip.yml` e `E:\supoclip\portainer-stack-riquest.yml`): `TRANSCRIPTION_LANGUAGE=auto`, `SUBTITLES_ONLY_FOREIGN_LANGUAGE=true`, `SUBTITLE_TARGET_LANGUAGE=pt-BR`, `LOCAL_WHISPER_MAX_DURATION_SECONDS=480`.
- **Correção do travamento em 30% (`src/media/transcription.py`):**
  - Extração de áudio em `32k` mono MP3 (era `64k`).
  - Quebra automática em blocos de `5 min` (`300s`) sempre que o áudio passar de `8 min` (`480s`) ou `10 MB` (era `1200s` / `23 MB`).
  - Timeout por requisição Whisper API reduzido de `180s` para `65s`.
  - Bloqueio do fallback para Whisper local em CPU PyTorch em vídeos `> 480s` (evita travar o worker por 15–25 min no `_WHISPER_LOCK`).
- **Build & Testes:** CPU-only (`BACKEND_CPU_ONLY=true`), `15/15` testes OK dentro do container (`8` novos de legenda/fast-whisper + `4` cascata Whisper + `3` anti-bot YouTube).
- **Imagem GHCR:** `ghcr.io/alexbuzatto/supoclip-backend:v1.1.11` (+ `:latest`) — `sha256:dd2e30268891e2ddc2f829599f97491050efa8aa4fd3ea4b0b18058d4b04b99c`.

### 2. ZapSender `v3.8.57` (commit `1cf5141`, tag `v3.8.57`, push em `origin/main` + GHCR)
- **Proteção contra sequestro de Shorts para 16:9 (`VulcanoAutonomousAgentService.ts` + `VulcanoStrategyIntelService.ts`):**
  - Demandas `9:16_VERTICAL` explícitas nunca mais são convertidas para `16:9_HORIZONTAL`.
  - Modo `formatIsAuto` limita 16:9 a no máximo 1 a cada 4 vídeos usando `recentPublishedFormats` (bloqueia se houve `16:9_HORIZONTAL` nos últimos 3 posts).
  - `SUBSCRIBER_ACCELERATION` não força mais override horizontal em canais Shorts.
- **Fim dos vídeos horizontais de ~1 min:** `isHorizontalClipTooShort` subiu de `< 75s` para `< 120s`, com resgate automático para `9:16_VERTICAL` se o retry `extended` ainda vier curto em demandas não-estritas.
- **Scout ágil (`4–20 min`):** bônus `+22` para vídeos `4–20 min`, `+8` para `20–30 min`, penalidade `-18` para `> 40 min`.
- **Menos burocracia / menos descartes:** `isVerticalNarrativeClipTooShort` caiu de `< 35s` para `< 15s`; `reviewAndApprovePackageAsDirector` mantém aprovação prática sem descartar o último MP4 pronto por críticas subjetivas.
- **Decisão preservada:** `auditFinalPackageBeforePublish` manteve o loop de revisão Compliance → Copywriter para não quebrar o contrato validado em `vulcanoStrategyComplianceCouncil.test.ts`.
- **Testes & Typecheck:** Vitest `7/7` suítes (`39/39` testes), `API_TSC=0`, `WEB_TSC=0`.
- **Imagens GHCR:**
  - `ghcr.io/alexbuzatto/zapsender-api:v3.8.57` (+ `:latest`) — `sha256:f648d5a1a04488c307c56f92a006fe0640746de50628a176cf01d08760eec74a`
  - `ghcr.io/alexbuzatto/zapsender-web:v3.8.57` (+ `:latest`) — `sha256:35a966cc52aa191b2f0c1732f34978cc25f1555efc752ec2eca664651818efba`

---

## 2026-12-26 — Fidelidade Estrita à Demanda e Otimizador de Pesquisa IA (`ZapSender v3.8.58`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, fidelidade, scout, keywords, release]`
- **commit:** `400db5b` (tag `v3.8.58`, push em `origin/main` + GHCR)

### Causas raízes corrigidas
1. **Nível 4 (`buildChannelRescueQueries`) abandonava o assunto em demandas específicas:** quando a busca principal secava, `runAutonomousCycle` caía em pautas irmãs do canal (`brandContext.searchKeywords` / `"lendas do futebol brasileiro"`) e zerava `subjectContext`. Agora o Nível 4 é restrito **apenas** a demandas `GENERIC_VIRAL`.
2. **Vazamento de `brandContext.searchKeywords` e truncamento em 4 palavras:** `extractDemandSubjectContext` e `buildScoutSearchPlan` puxavam palavras-chave do canal para demandas específicas e cortavam frases em 4 palavras (ex.: perdendo `"Wright"`). Agora priorizam primeiro as keywords do usuário (até 6 palavras) e não vazam `brandContext.searchKeywords` quando `nicheTitle` está preenchido.
3. **Falso positivo por primeiro nome comum no `scoutVideo` e `doesTaskMatchDemand`:** adicionado filtro `COMMON_GIVEN_NAME_TOKENS` (`roberto`, `carlos`, `jose`, `joao`, etc.) exigindo tokens distintivos (e `>= 2` matches distintivos quando disponíveis, senão match no título).
4. **IA de "Melhorar com IA" inventando novos assuntos (`VulcanoKeywordOptimizerService.ts`):**
   - `filterKeywordsStrictlyToUserSubjects` descarta qualquer sugestão da IA sem âncora do usuário, com novo nome próprio capitalizado/ano não digitado pelo usuário, ou com `>= 2` palavras fora da whitelist neutra de formato (`entrevista`, `podcast`, `história`, `análise`, etc.).
   - `POST /vulcano/optimize-search-keywords` delegado ao novo serviço; prompts de `POST /vulcano/generate-briefing` e `enhanceChannelEditorialProfile` receberam regra explícita proibindo inventar novos temas/pessoas/times.

### Verificação & Imagens GHCR
- Vitest `8/8` suítes (`74/74` testes), `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.58` (+ `:latest`) — `sha256:2778470e0c0f72a3bb9921e804063269f3ef6c56b7cf682ed6503a9f59cbfed5`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.58` (+ `:latest`) — `sha256:15e9dc0256f56e912000c070f79e028fcf7a0266d48879b100e42c859abda455`


---

## 2026-12-26 — Agendamentos BRT, Visibilidade na Aba `Agendados` e Categoria do Nicho como Regra Principal (`ZapSender v3.8.59`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, agendamentos, brasilia, categoria, nicho, release]`
- **commit:** `431f7b1` (tag `v3.8.59`, push em `origin/main` + GHCR)

### 1. Agendamentos & Horários em Horário de Brasília (`Agendados = 0` corrigido)
- **`VulcanoDemandService.ts`:** `getOptimalPublishTime` e `getCustomScheduleDate` passaram a calcular slots no fuso `America/Sao_Paulo` (`buildSaoPauloDate`, UTC-3) em vez do UTC do container.
- **`VulcanoAutonomousAgentService.ts`:**
  - Corrigidos `staggeredPrimaryAccountId` e `shouldScheduleYtPeak` para que demandas de canal único / 1 post por dia no YouTube em `PEAK_TIMES_TREND_AGENT` ou `CUSTOM_TIME` agendem de fato em `SCHEDULED`.
  - Preservado status `SCHEDULED` em `pipelineHistory` (sem sobrescrever para `PUBLISHED`) e corrigido bug real em `runAutonomousCleanupSweep`: `isScheduledInQueue` agora é avaliado antes de `isPublished`/`isDup`, impedindo que a faxina automática remova itens agendados cujo `clipId` já entrou em `publishedClipIds`.
  - `getConsolidatedQueueTasks` enriquecido com `postIds`/`primaryPostId`/`accountName` (`SCHEDULED`), `plannedPublishFor`/`plannedScheduleLabel` (`PENDING`) e `upcomingSchedule` (próximo slot exato em BRT de cada demanda ativa).
- **`apps/api/src/routes/video.ts`:** adicionado suporte a `scheduleForPeak` em `POST /vulcano/publish-immediate` e nova rota `POST /vulcano/schedule-clip`.
- **`VulcanoTaskListClean.tsx`:** formatação em horário de Brasília, selo `Previsto` + botão **Agendar** na aba `Na Fila`, botões **Publicar Agora** / **Cancelar** na aba `Agendados`, e painel **"Agenda Prevista das Próximas Postagens (Horário de Brasília)"** dentro de `Agendados`.

### 2. Categoria do Nicho como Regra Principal
- **`VulcanoCategoryProfileService.ts` (novo):** perfis centralizados para `SPORTS`, `HUMOR`, `HORROR`, `SERIOUS`, `CURIOSITY`, `FINANCE`, `TECH` e `CUSTOM` com rótulos PT-BR, âncora primária de busca, palavras-chave de domínio, filtro anti-homônimos (`offCategoryNoiseTerms`, ex.: bloquear K-pop `"ZICO"` e pássaro `"Garrincha"` em `SPORTS`), tokens modificadores permitidos e diretiva obrigatória de prompt.
- Conectado em `extractDemandSubjectContext`, `buildScoutSearchPlan`, `scoutVideo`, `reviewAndApprovePackageAsDirector`, `discoverViralTrendForGenericDemand`, `VulcanoKeywordOptimizerService`, `POST /vulcano/generate-briefing` e `VulcanoEditorialCuratorService.enhanceChannelEditorialProfile`.

### Verificação & Imagens GHCR
- Vitest `9/9` suítes (`77/77` testes), `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.59` (+ `:latest`) — `sha256:808fa6593ce76545b6e435bfc9aa35a618d9a396bfdd1c6d3d617863a160ca54`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.59` (+ `:latest`) — `sha256:ada97798b135ba83499e60e0bc8557595b02ed081b8e303bdf7f424ae59574ce`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.59`.


---

## 2026-12-28 — Blindagem Anti-404 de Mídia SupoClip & Sync Pós-Agendamento (`ZapSender v3.8.60`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, supoclip, 404, agendamentos, faxineiro, release]`
- **commit:** `de02431` (tag `v3.8.60`, push em `origin/main` + GHCR)

### 9 pontos de falha mapeados e corrigidos
1. **`runAutonomousCycle` (`existingTasks`):** agora consulta `getProtectedScheduledMediaRefs({ includePendingQueueForActiveDemands: true })` e `VulcanoFailedQueueService.isHoldingMediaFor()` antes de chamar `deleteTask` ou marcar o vídeo como esgotado.
2. **`TOP_HIGHLIGHTS` apagando tarefa pai cedo demais:** `distributeAcrossActiveNetworks` agora passa `singleBestExhausted: sliceMode === 'SINGLE_BEST'` (em vez de `!== 'SEQUENTIAL_SERIES'`), preservando os demais cortes `AWAITING_APPROVAL` da mesma tarefa.
3. **`getProtectedScheduledMediaRefs()` ampliado:** agora também protege `pipelineHistory` em `SCHEDULED`, tarefas em voo (`activeInFlightTaskIds` + `liveState.taskId`) e, quando solicitado, itens `AWAITING_APPROVAL` de demandas ativas (sem proteger demandas `PAUSED`/`COMPLETED`).
4. **`purgeFailedVideoEverywhere()`:** preserva irmãos `SCHEDULED`/`PUBLISHED`/`AWAITING_APPROVAL` da mesma tarefa; quando há irmão protegido, apaga apenas o `clipId` específico com `{ skipAutoDeleteTask: true }`.
5. **Expurgo `evictedForDiskLimit` (2 pontos):** checa `getProtectedScheduledMediaRefs` antes de chamar `deleteClip` e respeita `skipAutoDeleteTask` quando a tarefa pai ainda está protegida.
6. **`syncCompletedClipsFromSupoClip()` com clipe em `Falhas`:** agora contabiliza `hasProtectedClipInTask` e `validUnpublishedInTask++`, impedindo exclusão da tarefa pai.
7. **`cancelStaleTasks()` blindado:** novo parâmetro `protectedTaskIds?: Set<string>` impede cancelar/deletar tarefas protegidas (mesmo antigas/em erro).
8. **Sincronização pós-disparo/falha de agendamentos (`handleScheduledPostFinalOutcome`):** conectado em `omnichannelService.ts` (`executeScheduledPost`) e `omnichannelScheduleWorker.ts` (`catch` definitivo) — atualiza `SCHEDULED` → `PUBLISHED` no sucesso (acionando faxina protegida) e remove fantasma `SCHEDULED` + desperta scheduler na falha definitiva.
9. **`syncCompletedClipsFromSupoClip()` em erro `502`/timeout:** `.catch(() => [])` trocado por `.catch(() => null)` para nunca confundir erro transitório de rede com "0 clipes" e apagar a tarefa.

### Verificação & Imagens GHCR
- Vitest `12/12` suítes (`96/96` testes, incluindo novo [vulcanoMediaProtection404.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoMediaProtection404.test.ts) e `omnichannelScheduleRecovery.test.ts`), `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.60` (+ `:latest`) — `sha256:9545c018db43c73e4fcde40d810fda0ccc4016921d5da0aa095878c1df4c4c84`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.60` (+ `:latest`) — `sha256:dd1914aa3a4261333f25e544e50bb0fb781d324712478f86c9aecafc23f27832`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.60`.


---

## 2026-12-28 — Confiabilidade e Status do 1º Comentário Oficial do YouTube (`ZapSender v3.8.62`)

- **origem:** Antigravity
- **tags:** `[zapsender, youtube, primeiro-comentario, oauth, retry, release]`
- **commit:** `b6d57fa` (tag `v3.8.62`, push em `origin/main` + GHCR)
- **nota:** `v3.8.61` já havia sido criada pelo commit paralelo `9c7c050` (*Vulcano Mascote especialista completo e criação de demandas*).

### Melhorias implementadas (100% oficiais — próprio canal no próprio vídeo)
1. **`omnichannelService.ts` (`postYouTubeTopLevelComment`):**
   - Espera inicial de `5s` pós-upload antes da 1ª tentativa (dá tempo para o YouTube indexar o vídeo recém-enviado).
   - Retry automático em erros transitórios (`404 videoNotFound`, `429`, `5xx`, processamento/rede) com backoff de `10s` e `20s`.
   - Falha rápida (sem retry) com diagnóstico explícito para escopo OAuth insuficiente (`youtube.force-ssl`) e comentários desativados.
   - Persistência de `pinnedCommentText` (junto de `pinnedCommentPosted` / `pinnedCommentError`) em `publishPost` e `executeScheduledPost`.
2. **`VulcanoDemandService.ts` & `VulcanoAutonomousAgentService.ts`:**
   - Campos `pinnedCommentPosted`, `pinnedCommentText` e `pinnedCommentError` propagados em `publishedHistory`, `distributeAcrossActiveNetworks` e `getConsolidatedQueueTasks` (tanto do banco quanto do histórico).
3. **`VulcanoTaskListClean.tsx`:**
   - Badge **`1º comentário`** (ciano, tooltip com o texto) ou **`1º comentário falhou`** (âmbar, tooltip com o motivo real/aviso OAuth) nos cards da aba `Concluídas`.

### Verificação & Imagens GHCR
- Vitest `6/6` suítes (`51/51` testes, incluindo 3 novos testes em [vulcanoSubscriberGrowth.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoSubscriberGrowth.test.ts)), `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.62` (+ `:latest`) — `sha256:779bc317cb00a7ce3b8e43d6d6420d7d28782b761c61fa28f8f67c29599e66a6`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.62` (+ `:latest`) — `sha256:5c66ad1f8511c1102e7b6137f8a70b0603dfb44773c4bc5b6ef30b5b227cf5b9`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.62`.


---

## 2026-12-28 — Compliance Anti-Arquivo de TV, Teto 58s YouTube Shorts & Radar Content ID (`ZapSender v3.8.63`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, compliance, copyright, content-id, shorts, youtube, release]`
- **commit:** `5e45587` (tag `v3.8.63`, push em `origin/main` + GHCR)

### Caso real corrigido
- `"Diego Maradona and Butragueño - Rare interview/entrevista in 1986 in Spa 🔥 #Shorts"` (`1:42`) passou pelo Compliance e levou bloqueio mundial por Content ID (limite de duração de Shorts).

### 4 camadas de blindagem implementadas
1. **Emissoras e arquivos internacionais (`VulcanoComplianceAndCouncilService.detectRestrictedCopyrightOwner`):** adicionados `RTVE`, `TVE`, `Movistar`, `Mediapro`, `LaLiga`, `El Chiringuito`, `TyC Sports`, `TV Pública`, `Telefe`, `El Trece`, `Fox Sports`, `BBC`/`BBC Sport`, `ITV`, `Sky Sports`, `BT Sport`, `DAZN`, `RAI`/`RAI Sport`, `Mediaset`, `Canal+`, `INA`, `TF1`, `ARD`, `ZDF`, `AP Archive`, `Reuters`, `Getty Images`, `British Pathé`, `Olympic Channel`, `World Cup Archive`.
2. **Filtro anti-arquivo de TV antigo (`detectVintageTvArchiveRisk`):** bloqueia **antes do corte** gravações brutas e entrevistas antigas de TV (`1950–2004`, ex.: `"Rare interview in 1986"`) mesmo repostadas por canais terceiros, preservando liberação para podcasts modernos e canais de história/análise (`MODERN_PODCAST_OR_ANALYSIS_REGEX` inclui `historia`). Refinado para não dar falso positivo apenas por `de 1981` / `em 1981` sem sinal de arquivo televisivo.
3. **Teto seguro `<= 58s` para YouTube Shorts (`VulcanoAutonomousAgentService` + `auditFinalPackageBeforePublish`):** `clipLength: 'medium'`, instrução anti-Content ID (`25–58s`), `computeCompositeClipScore` com `+12` (`25–58s`) e `-28` (`> 60s`), e bloqueio pós-corte `enforceShortsMax60` quando `> 60s` em demandas com `antiCopyrightFilter !== false` (sem `60_90_COMPLETE_STORY`).
4. **Radar pós-publicação + Blacklist permanente (`omnichannelService.ts` + `VulcanoComplianceAndCouncilService`):** `fetchYouTubeVideosEngagement` passou a consultar `part=snippet,statistics,status,contentDetails`, detectando `rejectionReason === 'copyright'` e `regionRestriction.blocked` (`BR` ou `>= 20` países). Ao detectar bloqueio, `monitorVideosAndEngage` registra incidente `YOUTUBE_COPYRIGHT_BLOCKED` e adiciona vídeo + canal de origem em `vulcano_copyright_blacklist.json`, barrando reincidentes desde o `scoutVideo`.

### Verificação & Imagens GHCR
- Vitest `10/10` suítes (`94/94` testes, incluindo novo [vulcanoAntiCopyrightCompliance.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoAntiCopyrightCompliance.test.ts)), `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.63` (+ `:latest`) — `sha256:fd653b661297c90c1b03c648296a0c2c34523ab579adde798fd384b10474c8d6`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.63` (+ `:latest`) — `sha256:b236d608f35f1463093c3f10c4002837a8c3c62b59d73727ce832f4b9dd3e695`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.63`.


---

## 2026-12-28 — Upgrade da Autonomia do Agente Social / Comunidade (`ZapSender v3.8.64`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, comunidade, social, comentarios, multi-canal, cota, release]`
- **commit:** `cdda969` (tag `v3.8.64`, push em `origin/main` + GHCR)

### 5 melhorias implementadas
1. **Retry automático de respostas com falha (`VulcanoAutonomousAgentService.ts`):** `commentId` só é adicionado em `processedCommentIds` quando o resultado NÃO é `REPLY_FAILED`/`LIKE_FAILED` (protegido contra spam no mesmo ciclo por `attemptedInThisRun`), garantindo retry automático no próximo ciclo de 15 min após falhas transitórias de rede/OAuth.
2. **Suporte multi-canal YouTube (`omnichannelService.ts`):** novo `fetchAllYouTubeChannelsEngagement` (com fallback para `fetchYouTubeVideosEngagement` se `findMany` não retornar contas) e suporte a `accountId` em `fetchYouTubeVideosEngagement`, `replyToYouTubeComment`, `likeYouTubeComment` e `moderateYouTubeComment` — cada resposta/moderação sai exatamente pelo canal dono do vídeo.
3. **Proteção de cota da YouTube Data API v3 (`schedulerSettings`):** novos campos persistidos `communityAutoReplyEnabled` (`true`), `maxCommunityRepliesPerCycle` (`8`, clamp `1..25`) e `maxCommunityRepliesPerDay` (`30`, clamp `5..150`, contado em `America/Sao_Paulo`), evitando que um Short viral esgote a cota diária usada para uploads.
4. **Telemetria real no Centro de Comando (`SOCIAL`):** `monitorVideosAndEngage` agora reporta `HEALTHY` / `DEGRADED` para `SOCIAL` e registra incidente `YOUTUBE_COMMENTS_SCOPE_LIMITED` (`WARN`) quando faltar escopo `youtube.force-ssl`.
5. **Toggle próprio na UI (`VulcanoAgentWarRoom.tsx`) + contra-pergunta natural:** botão `Pausar Auto-Resposta` / `Ativar Auto-Resposta` no painel do Scheduler (com resumo da proteção `máx. 8/ciclo • 30/dia`) e prompt atualizado (limite `145` chars) incentivando contra-pergunta curta e natural quando o inscrito abre debate.

### Verificação & Imagens GHCR
- Vitest `6/6` suítes (`41/41` testes, incluindo novo [vulcanoSocialAgentAutonomy.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoSocialAgentAutonomy.test.ts)), `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.64` (+ `:latest`) — `sha256:4dae4627cbed8bb7b3c781880b4f254f3282c5581ebfce96a2390b5154db8782`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.64` (+ `:latest`) — `sha256:85e7adcfd2335fca43008d21cc54eb934aa348d88766994155f49afd4230e2ca`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.64`.



---

## 2026-12-28 — Paginação na Esteira de Produção & Fila do Vulcano (`ZapSender v3.8.65`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, web, ui, paginacao, release]`
- **commit:** `b18792a` (tag `v3.8.65`, push em `origin/main` + GHCR)

### Alteração implementada
- **[VulcanoTaskListClean.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoTaskListClean.tsx):**
  - Adicionada paginação client-side na aba **2. Produção & Fila**, eliminando a rolagem vertical infinita.
  - Estado de `currentPage` (padrão `1`) e `pageSize` (padrão `10`, opções `10 / 20 / 50`), com helper `buildPageNumbers` compacto com reticências (`…`).
  - Reset automático para a página `1` ao alterar `statusFilter`, `demandFilter`, `platformFilter`, `searchQuery` ou `pageSize`, e clamp se a lista encolher.
  - Seleção em lote (`Selecionar visíveis`) passou a atuar apenas sobre os itens selecionáveis da página atual (`paginatedTasks`).
  - Barra de paginação abaixo da lista com contador (`Mostrando X–Y de Z vídeo(s)`), seletor por página e botões Primeira / Anterior / Páginas / Próxima / Última com rolagem suave até o topo da lista (`listTopRef`).

### Verificação & Imagens GHCR
- `WEB_TSC=0`, `API_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.65` (+ `:latest`) — `sha256:5decacd231b4d63db77365df0e96283a4ba3fd55280626fdb4b22230ca54791a`
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.65` (+ `:latest`) — `sha256:e7f837050ef301cc61764e962bc2cc1622d581caba222693439b53788812d0f2`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.65`.



---

## 2026-12-28 — Previsão Determinística por Cota de Canal & Aba Agendados Limpa (`ZapSender v3.8.66`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, fila, agendados, previsao, cota, ui, release]`
- **commit:** `78c5cc7` (tag `v3.8.66`, push em `origin/main` + GHCR)

### Por que esta opção (Opção 2 aprimorada)
- Manter `Na Fila` como estoque dinâmico ordenado por score viral (deixando o melhor corte sempre subir à frente quando abrir cota) e exibir **Agendados** apenas quando houver agendamentos reais no banco evita travar precocemente a grade, mantendo o controle de horários previsível e honesto.

### Alterações implementadas
1. **[VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts):**
   - Novos helpers `getTomorrowStartSaoPaulo(ref)` (`00:00 BRT` = `03:00 UTC` do dia seguinte) e `getDeterministicPeakForecastTime(...)` (remove jitter aleatório de `0..14 min` na previsão para que o horário não fique pulando a cada polling).
   - Ambos os cálculos (`plannedPublishFor` / `plannedScheduleLabel` dos cards em `Na Fila` e `upcomingSchedule`) agora verificam se **todos os canais vinculados já esgotaram a cota diária hoje** (`channelExhaustedToday`), projetando corretamente para **amanhã** com nota explícita (`Cota do canal encerrada hoje • amanhã` / `cota canal amanhã`).
   - `VulcanoDemandService.ts` não foi alterado (preservando modificações paralelas existentes no working tree).
2. **[VulcanoTaskListClean.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoTaskListClean.tsx):**
   - Aba **`Agendados`** agora só aparece quando `counts.SCHEDULED > 0 || statusFilter === 'SCHEDULED'` (mesmo padrão da aba `Falhas`).
   - Novo botão **`Agenda`** na barra de ações rápidas (ao lado de `Limpar Fracos` / `Atualizar`) para abrir/fechar sob demanda o painel **Agenda Prevista das Próximas Postagens (Horário de Brasília)** com nota explicando que agendamentos confirmados aparecem na aba `Agendados`.
   - Tooltip do selo `Previsto • ...` em `Na Fila` agora deixa claro que é uma estimativa não definitiva e indica o botão `Agendar` para cravar data/hora real.
3. **[vulcanoQueueForecastAndSchedule.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoQueueForecastAndSchedule.test.ts):**
   - Novos testes unitários cobrindo virada de dia BRT (`00:00 BRT`), determinismo de minutos `:00` e projeção para amanhã sem jitter quando o canal vinculado está com cota esgotada (`10/5`).

### Verificação & Imagens GHCR
- Vitest: `4/4` suítes (`27/27` testes — `vulcanoQueueForecastAndSchedule`, `vulcanoQueueAndSync`, `vulcanoMultiChannelPublisher`, `vulcanoDemandChannelQuotas`).
- TypeScript: `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.66` (+ `:latest`) — `sha256:d86dd73c335a39660ae9fc80e869dc0225e280eb5bb763a483c75b6da2e83d5a`
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.66` (+ `:latest`) — `sha256:93f1b36fc9a805307a0103c52c3f4b038f17b7274e51191c0f292c1a8073eaca`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.66`.



---

## 2026-12-29 — Diagnóstico Real de Limite 24h do YouTube & Poda de Duplicados na Aba Falhas (`ZapSender v3.8.67`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, falhas, youtube, upload-limit, duplicados, release]`
- **commit:** `cafea68` (tag `v3.8.67`, push em `origin/main` + GHCR)

### Correções implementadas
1. **[VulcanoFailedQueueService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoFailedQueueService.ts):**
   - `classifyFailureKind`: passou a classificar mensagens de anti-duplicação (`detectados como duplicados`, `já foram publicados`, `nenhum vídeo repetido será enviado`, `corte duplicado`, `vídeo duplicado`) como **`BLOCKED_PERMANENT`** (não entram mais na aba `4. Falhas` e cards legados já salvos são podados automaticamente no load).
   - `buildFailureDiagnosis` + `classifyFailureKind`: adicionados códigos **`YOUTUBE_UPLOAD_LIMIT_EXCEEDED`** (`exceeded the number of videos they may upload` / `uploadLimitExceeded`) e **`YOUTUBE_QUOTA_EXCEEDED`** (`quotaExceeded`), classificados como **`CREDENTIAL_OR_CONFIG`** (sem auto-retry prematuro, `maxAutoRetries: 0`), com diagnóstico claro explicando que **não é erro de OAuth/conexão** e preservando o MP4 para retry manual após a janela móvel de 24h do YouTube liberar.
   - `withDiagnosis`: passa a reclassificar automaticamente cards `PUBLISH_ERROR` / `TRANSIENT` legados ao carregar ou listar, preservando `mediaCleaned: false`.
2. **[vulcanoAutoHealAndPurge.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoAutoHealAndPurge.test.ts):**
   - Adicionados 2 testes cobrindo poda/bloqueio de duplicados e diagnóstico/reclassificação automática do limite móvel de 24h do YouTube.

### Verificação & Imagens GHCR
- Vitest: `3/3` suítes (`24/24` testes — `vulcanoAutoHealAndPurge`, `vulcanoMediaProtection404`, `vulcanoQueueAndSync`).
- TypeScript: `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.67` (+ `:latest`) — `sha256:50fd7779515c024e6db980f30cf5711157ba4cda61eaea35e41e9e5c4adcbb42`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.67` (+ `:latest`) — `sha256:f21cdf9148cb99e2b0b7a4fc2cc0306c2c60964b806054c4c8b72657c8e57ea8`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.67`.



---

## 2026-12-30 — Copy, Títulos, CTA Contextual & Hashtags Sem Fusão de Nomes (`ZapSender v3.8.70`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, copy, hashtags, cta, youtube, release]`
- **commit:** `0ec5fd1` (tag `v3.8.70`, push em `origin/main` + GHCR)

### Caso real corrigido
- Publicação no YouTube Shorts saiu como `"ZICO ROBERTO WRIGHT: O dia em que o árbitro perdeu o controle 🔥 #Shorts"`, com o título repetido duas vezes na descrição, texto genérico `"Assista até o final!"`, CTA `"Gostou da jogada?"` em corte de podcast sobre arbitragem (`@Basticast`), e hashtag colada `#ZICOROBERTOWRIGHT`.

### Correções implementadas
1. **[VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts):**
   - `extractDemandSubjectContext`: preservou `coreAnchorTokens` intactos, passou a extrair entidades contíguas (`subjectEntities`) com preservação de prefixos curtos (`ZÉ` → `Zé Roberto Wright`), formatação Title Case para ALL-CAPS (poupando siglas) e corte por `:`/`—`/` - ` (`Garrincha: O Magia do Povo` → `Garrincha`). Para `"Porque. ZICO NUNCA CITA ZÉ ROBERTO WRIGHT?"` agora gera `subjectEntities = ['Zico', 'Zé Roberto Wright']` e `primarySubject = 'Zico & Zé Roberto Wright'`.
   - `buildPlatformCopyFallback`:
     - Evita prefixos colados ou gigantes no título (`prefixSubject`).
     - Deduplica a 1ª linha da descrição contra o título (`dedupeCaptionAgainstTitle`), impedindo repetição no `fullContent`.
     - Substitui o fallback genérico `"Assista até o final!"` por trecho real da transcrição (`clipText`) ou frase contextual de conversa/podcast (ex.: `Trecho marcante da conversa no canal Basticast...`).
     - Adapta CTA `"Gostou da jogada?"` → `"Curtiu essa história?"` em cortes de podcast/entrevista/arbitragem (regex Unicode-safe para `á`, `é` e nomes `*cast`), preservando intacto em cortes de gol/drible/lance.
     - Gera hashtags individuais reais (`#Shorts #Zico #ZeRobertoWright #Futebol #Podcast`) e desfaz hashtags coladas vindas da IA (`sanitizeMergedHashtags`).
2. **[vulcanoCopyAndSubjectFormatting.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoCopyAndSubjectFormatting.test.ts):** 5 testes unitários cobrindo todos os cenários acima.

### Verificação & Imagens GHCR
- Vitest: `7/7` suítes (`74/74` testes — `vulcanoCopyAndSubjectFormatting`, `vulcanoCuratorAndCompliance`, `vulcanoDemandFidelityAndKeywordOptimizer`, `vulcanoFailureAndRotation`, `vulcanoSchedulingAndCategoryEnforcement`, `vulcanoChannelAutonomy`, `vulcanoStrategyComplianceCouncil`).
- TypeScript: `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.70` (+ `:latest`) — `sha256:f22a9061a413de145c31467e325a1e480cde79d66426f2fa97772941e0904041`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.70` (+ `:latest`) — `sha256:cd97fc2f6936e66d3bd2001f79482be13d44b84af89b208d2230037e0f31d0c2`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.70`.



---

## 2026-12-30 — Agente de Melhores Horários Real, Anti-Colisão por Canal & Fim de Rajadas (`ZapSender v3.8.71`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, academia, agendamentos, horarios, anti-colisao, anti-rajada, youtube, release]`
- **commit:** `2e68b52` (tag `v3.8.71`, push em `origin/main` + GHCR)

### Bugs corrigidos
1. **Horários aprendidos pela Academia ignorados no agendamento real:** `getLearnedOptimalHours` era consultado apenas para montar texto de exibição (`optimalScheduleMap`), nunca na escolha real do horário de YouTube e demais redes.
2. **Colisão entre demandas no mesmo canal:** `getOptimalPublishTime` olhava somente o último post da demanda isolada — 5 demandas no mesmo canal (`jogadoreshistoricos`) caíam no mesmo pico.
3. **Rajada pós-20h BRT:** `forceImmediateYtForQuota` / `forceImmediateNonYtForQuota` desligavam o agendamento após o último pico e disparavam vários uploads seguidos no mesmo minuto, estourando o limite móvel de 24h do YouTube.

### Correções implementadas
1. **[VulcanoAgentAcademyService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAgentAcademyService.ts):** `getLearnedOptimalHours` agora seleciona os melhores horários com distância mínima de `2h` e complementa com a grade da plataforma (`YOUTUBE: [12, 15, 18, 20]`, sem re-incluir horas já medidas com desempenho ruim via `!byHour.has(h)`).
2. **[VulcanoAutonomousAgentService.ts](file:///e:/ZapSender/apps/api/src/services/ai/VulcanoAutonomousAgentService.ts):**
   - Novos `resolveCollisionFreeChannelPublishTime` e `reserveImmediateChannelDispatch` (+ mapa `channelScheduledSlotReservations` limpo em `resetAntiDuplicationCacheForTests`).
   - Consulta **reservas em memória + `publishedHistory` de todas as demandas do mesmo canal + posts `SCHEDULED`/`PUBLISHING`/`PUBLISHED` no Prisma** (usando `targetPlatformsJson` real do schema) para escolher o próximo horário de pico livre com espaçamento mínimo (`1.5h–3h`).
   - Conectado no despacho real de **YouTube** e **não-YouTube** (com log `[Academia IA]` quando usa horários aprendidos), e bloqueia rajadas pós-20h (`!ytChannelPublishedRecently` / `!nonYtChannelPublishedRecently`).
   - Preview em `getConsolidatedQueueTasks` agora usa `previewReservedByChannel` para mostrar horários distintos entre demandas do mesmo canal.
3. **[vulcanoOptimalScheduleAndAntiCollision.test.ts](file:///e:/ZapSender/apps/api/src/services/ai/__tests__/vulcanoOptimalScheduleAndAntiCollision.test.ts):** 5 novos testes unitários cobrindo distribuição, prioridade de horários aprendidos, anti-colisão entre 3 demandas, post `SCHEDULED` no banco e anti-rajada pós-20h BRT.

### Verificação & Imagens GHCR
- Vitest: `7/7` suítes (`48/48` testes — `vulcanoOptimalScheduleAndAntiCollision`, `vulcanoSchedulingAndCategoryEnforcement`, `vulcanoMultiChannelPublisher`, `vulcanoQueueForecastAndSchedule`, `vulcanoAgentAcademy`, `vulcanoHybridScoutAndSla`, `vulcanoQueueAndSync`).
- TypeScript: `API_TSC=0`, `WEB_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.71` (+ `:latest`) — `sha256:c01444b9974168d08724645b6b1c3741607716abde0000cd10dc3f7011d2d563`
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.71` (+ `:latest`) — `sha256:e0c1335f4fa8f9a2e2bb8f213bfaeb4c8fa7ea86e6dd4522b7dcaf31cef9bd5c`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.71`.



---

## 2026-12-30 — Escritório 3D Vivo em WebGL (`ZapSender v3.8.72`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, office-3d, webgl, threejs, r3f, astar, wasd, release]`
- **commit:** `5b76a24` (tag `v3.8.72`, push em `origin/main` + GHCR)
- **inspiração conceitual:** `vitormenoli/agent-office-3d` (reimplementado 100% procedural e original para os agentes do Vulcano, zero assets `.glb` ou CDNs externos — 100% compatível com a CSP restrita do Next.js).

### Arquitetura modular (`apps/web/src/components/video-clipping/office3d/`)
- **[navGrid.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/navGrid.ts):** layout completo (`22m × 20m`), 8 estações (`director`, `scout`, `compliance`, `supoclip`, `copywriter`, `publisher`, `community`, `algorithm`), 10 POIs de café/lounge/holo-table, obstáculos estáticos e **pathfinding A*** 8-direcional com prevenção de corte de quina.
- **[crowdSim.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/crowdSim.ts):** simulação em tempo real (9 personagens: 8 agentes + Hermes) com separação entre avatares, pausas autônomas para café/sofá/holo-table (até 3 agentes ociosos no modo `WORK`, todos no modo `CAFE`), celebração com confete ao finalizar etapa e despacho rápido do Hermes (`2.45 m/s`) levando cubo de dados luminoso até a estação ativa.
- **[RobotCharacter3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/RobotCharacter3D.tsx):** robôs/androides articulados estilizados em Three.js puro (piscar LED natural, digitação rápida, caneca com vapor animado no café, caminhada, sentar na cadeira, confete 3D, coroa tripla no Diretor Vulcano, acabamento pérola/ouro + cubo luminoso no Hermes) e badges `<Html>` sem fontes CDN.
- **[OfficeEnvironment3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/OfficeEnvironment3D.tsx):** sede cyber-executiva 3D procedural com 8 estações clicáveis (monitor vertical 9:16 com barra de progresso no SupoClip, telões laterais no Vulcano), mesa holográfica giratória central, bar de café espresso com vapor, sofá lounge, plantas e racks de servidor com LEDs piscando.
- **[OfficeCameraControllers.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/OfficeCameraControllers.tsx):** câmera **Orbital 360°** com voo suave ao clicar no agente/sala, modo **Seguir Hermes** e modo **1ª Pessoa (`WASD`/Setas + arrastar mouse para olhar + `ESC`)**.
- **[VulcanoLiveOffice3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/VulcanoLiveOffice3D.tsx):** detector WebGL, `SceneErrorBoundary`, HUD superior (câmera + ocupação em tempo real) e barra inferior de foco rápido nas 8 salas + Café.
- **[VulcanoIsometricOffice.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoIsometricOffice.tsx):** importação dinâmica `next/dynamic(..., { ssr: false })` e toggle **`Mundo 3D Vivo` / `Diorama 2.5D`** (padrão: `Mundo 3D Vivo`), preservando integralmente chat ao vivo, modais de sala, cotas e Telegram.

### Dependências adicionadas (`apps/web/package.json` + `package-lock.json`)
- `three@0.188.0`, `@react-three/fiber@9.8.2`, `@react-three/drei@10.7.9`, `@types/three@0.188.0` (sem conflitos com React 19.2.8).

### Verificação & Imagens GHCR
- `WEB_TSC=0`, `WEB_BUILD=0` (Next.js 16.3.3 Turbopack, `39/39` páginas), `API_TSC=0`.
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.72` (+ `:latest`) — `sha256:460107c16c52c505e4b3c8e67e70205f938a16ac96089b41bcf8e1c33b2aa499`
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.72` (+ `:latest`) — `sha256:e75198f328d9ac4074aa8c05c290d294814f3a17c36a6cee24aabd0e91a32ba2`
- `portainer-stack-riquest.yml` (local) já apontado para `:v3.8.72`.

---

## 2026-12-30 — Escritório 3D Vivo Fiel ao Diagrama Isométrico, Robôs Chibi & Mobiliário Executivo (`ZapSender v3.8.73`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, office-3d, webgl, isometric, chibi-robots, glass-walls, release]`
- **commit:** `534c0af` (tag `v3.8.73`, push em `origin/main` + GHCR)
- **motivação:** Reconstruir o motor WebGL `v3.8.72` para reproduzir fielmente o diagrama `vulcano-office-diorama.jpg` e `vulcano-cafe-lounge.jpg`, trocando o galpão aberto e os robôs escuros quadrados pela planta em diamante escalonado com divisórias de vidro, mobília executiva quente e robôs Chibi pérola arredondados.

### Mudanças Aplicadas (`apps/web/src/components/video-clipping/office3d/`)
- **[navGrid.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/navGrid.ts):** grade `CELL_SIZE=0.3` sobre a planta em diamante escalonado `3×3`, máscara `isInsideBuildingFloor`, obstáculos de paredes de vidro com vãos de porta abertos (`1.6m`), suporte a `seated: false` para o Publicador sobre o pad holográfico e POIs da Copa/Lounge reposicionados sem bloquear portas.
- **[crowdSim.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/crowdSim.ts):** respeita `spot.seated` (Publicador em pé, demais 7 sentados) e inicia Hermes sobre o corredor azul neon central `(0.4, 0.4)`.
- **[RobotCharacter3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/RobotCharacter3D.tsx):** robôs Chibi pérola-branco brilhantes com capacete colorido, fones redondos, visor curvo preto com olhos `^ ^` piscantes e sorriso LED, corpo/braços/pernas em cápsula, viseira holográfica AR com gráfico no Diretor Vulcano, maleta dourada + tablet ciano no Hermes e caneca de porcelana com vapor no café.
- **[OfficeEnvironment3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/OfficeEnvironment3D.tsx):** planta em diamante escalonado com corredor azul neon central, divisórias de vidro fosco ciano com portais abertos (`1.6m`), paredes cutaway quentes com LED cove colorido e móveis executivos (mesas de nogueira, cadeiras de couro, estante de livros coloridos, vasos brancos com plantas, copa de espresso com vapor, sofá de couro e mesa redonda), além de `THREE.CanvasTexture` 100% client-side (zero CDN/CSP violations) para gráficos, radar, escudo Compliance, celular 9:16 `#VIRAL POP!`, quadro kanban, ondas holográficas e dock YouTube/Instagram/TikTok.
- **[OfficeCameraControllers.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/OfficeCameraControllers.tsx) & [VulcanoLiveOffice3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/VulcanoLiveOffice3D.tsx):** câmera inicial isométrica `[18.2, 19.2, 18.2]` (`fov: 40`), foco nas salas sempre pelo lado aberto cutaway (`+X, +Z`), spawn `WASD` no corredor azul neon olhando para o Vulcano e botão `Visão Diagrama`.

### Verificação & Imagens GHCR
- `WEB_TSC=0`, `API_TSC=0`, `WEB_BUILD=0` (Next.js 16.3.3 Turbopack, `39/39` páginas).
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.73` (+ `:latest`) — `sha256:9117c8389895e45d8ae898829a68db7f1e9f58382c2035630f54701f69f632db`
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.73` (+ `:latest`) — `sha256:fd837bc6fa2f05c57fe0f0f47d5039219a1075d88a216ec75fc17e6c818b9f8e`
- `portainer-stack-riquest.yml` (local) atualizado para `:v3.8.73`.

---

## 2026-12-30 — Correção Modo Andar (WASD), Computadores em Todas as Mesas & Telas Animadas (`ZapSender v3.8.74`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, office-3d, wasd, animated-screens, bugfix, release]`
- **commit:** `65d318e` (tag `v3.8.74`, push em `origin/main` + GHCR)

### Causa Raiz do `Andar (WASD)` Travado & Correções
- `VulcanoIsometricOffice.tsx` mantinha 3 loops de animação 2D SVG (`setLivePhase` 38ms, `setHermesState` 60fps, `setAudioBars`/`setRadarAngle` 280ms) rodando mesmo em `WEBGL_3D`, recriando a prop inline `onExitFirstPerson` e resetando o `useEffect` de 1ª pessoa (câmera e teclas) a cada 38ms.
- **[VulcanoIsometricOffice.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoIsometricOffice.tsx):** pausa automática dos 3 loops 2D quando `renderEngine === 'WEBGL_3D'`.
- **[navGrid.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/navGrid.ts):** exportou `isInsideBuildingFloor` e adicionou `isFirstPersonWalkable` (colisão deslizante com vidros/mesas e passagem livre pelas portas `1.6m`) + obstáculo do novo hot-desk.
- **[OfficeCameraControllers.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/OfficeCameraControllers.tsx):** `onExitRef` desacoplado das dependências `[mode, camera, gl]`, spawn em `(3.35, 1.55, 3.35)` olhando o corredor neon para o Vulcano, mapeamento por `e.code` + `e.key` com `preventDefault()` (ignora inputs), limpeza no `blur`, drag-to-look em `window`, colisão deslizante por eixo e suporte a controles virtuais.
- **[RobotCharacter3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/RobotCharacter3D.tsx) & [VulcanoLiveOffice3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/VulcanoLiveOffice3D.tsx):** labels `<Html>` sem bloquear mouse (`disableHtmlPointer`), cliques na cena protegidos em `FIRST_PERSON`, hint movido para segunda linha do HUD (zero sobreposição) e **mini-pad de botões (`▲▼◄►⟲⟳`)** para mouse/touch.

### Computadores em Todas as Mesas & Telas Animadas ao Vivo
- **[OfficeEnvironment3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/OfficeEnvironment3D.tsx):**
  - `useAnimatedOfficeTextures` com 11 `THREE.CanvasTexture` animadas via round-robin (3 por tick `~0.03s`, zero CDN/CSP): gráficos âmbar vivos, barras KPI com scanline, radar 360° girando, grade de vídeos com seletor IA, FFT verde + checks de segurança, escudo pulsante, celular `#VIRAL POP!` ciclando legendas, **timeline NLE com playhead**, **editor de copy com digitação ao vivo**, **stream de comentários + corações subindo** e **ondas holográficas viajando**.
  - `DesktopWorkstationRig` instalado em todas as mesas (`executive`, `dual`, `triple`, `edit`, `imac`, `social`), púlpito duplo baixo no Publicador, laptop na Copa e novo **hot-desk coworking** com 2 monitores no canto livre do foyer.

### Verificação & Imagens GHCR
- `WEB_TSC=0`, `API_TSC=0`, `WEB_BUILD=0` (Next.js 16.3.3 Turbopack, `39/39` páginas).
- `WORKTREE_CLEANED=OK`.
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.74` (+ `:latest`) — `sha256:701c9a5740515fa9bf9621cee3f5fb51d028d697162b41cca98ecc63ef1c7951`
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.74` (+ `:latest`) — `sha256:19484cd356de2d5d44aefb16e22a3bc0ad7ce9bf7b426b59c8c588552e7a7a8a`
- `portainer-stack-riquest.yml` (local) atualizado para `:v3.8.74`.

---

## 2026-12-30 — Seletor Triplo no Escritório 3D: `3D Executivo` + `3D Cyber Arena` + `Diorama 2.5D` (`ZapSender v3.8.75`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, office-3d, cyber-arena, chibi-robots, multi-view, release]`
- **commit:** `0cdd855` (tag `v3.8.75`, push em `origin/main` + GHCR)

### O que foi entregue
- **[VulcanoIsometricOffice.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoIsometricOffice.tsx):** seletor triplo no cabeçalho com persistência em `localStorage` (`vulcano_office_render_engine`):
  1. **`3D Executivo`** (`WEBGL_3D` — diagrama escalonado com salas de vidro, robôs Chibi e telas vivas)
  2. **`3D Cyber Arena`** (`WEBGL_ARENA` — versão `v3.8.72` aberta com androides escuros articulados, mesa holográfica central giratória e telão panorâmico)
  3. **`Diorama 2.5D`** (`CLASSIC_2D` — arte isométrica estática)
- **[ArenaRobotCharacter3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/ArenaRobotCharacter3D.tsx) & [ArenaEnvironment3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/ArenaEnvironment3D.tsx):** restaurada a Cyber Arena da `v3.8.72` como módulo dedicado, agora também atualizada com telas animadas em tempo real (`useArenaLiveScreens`: telão de comando norte, radar, ondas, timeline), monitores secundários nas mesas e suporte completo ao modo `Andar (WASD)` corrigido.
- **[navGrid.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/navGrid.ts), [crowdSim.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/crowdSim.ts), [OfficeCameraControllers.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/OfficeCameraControllers.tsx) & [VulcanoLiveOffice3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/VulcanoLiveOffice3D.tsx):** `NavGrid` parametrizado (`minX`, `minZ`, `cellSize`), `createCyberArenaNavGrid()` + `isArenaFirstPersonWalkable()`, simulação em tempo real compartilhada para ambas as variantes (`EXECUTIVE_CHIBI` | `CYBER_ARENA`) e troca instantânea de câmera/iluminação/WASD.

### Verificação & Imagens GHCR
- `WEB_TSC=0`, `API_TSC=0`, `WEB_BUILD=0` (Next.js 16.3.3 Turbopack, `39/39` páginas).
- `WORKTREE_CLEANED=OK`.
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.75` (+ `:latest`) — `sha256:158fbeb7d01ef5136c0941bd96a5fb2717a7338a45b87720de334327c32ca0b6`
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.75` (+ `:latest`) — `sha256:906d7e0c4ad79ba0b96d43f71f3f1e5c0dfdf3b46a0f61d65dd2591b432f77c9`
- `portainer-stack-riquest.yml` (local) atualizado para `:v3.8.75`.


---

## 2026-12-30 — Panteão Mitológico + Crachás Flutuantes 3D + 4º Cenário `3D Estúdio Sims` (`ZapSender v3.8.76`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, office-3d, pantheon, sims-studio, stylized-humans, loft, release]`
- **commit:** `a567173` (tag `v3.8.76`, push em `origin/main` + GHCR)

### O que foi entregue
- **Panteão Mitológico & Crachás Flutuantes 3D:**
  - [vulcanoPantheon.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/vulcanoPantheon.ts): mapeamento canônico de nomes mitológicos (Vulcano, Hermes, Argos, Têmis, Cronos, Apolo, Atena, Afrodite, Íris), funções e paletas integrado na UI (`VulcanoIsometricOffice.tsx`, `VulcanoAgentWarRoom.tsx`, `VulcanoAgentAcademyPanel.tsx`), no backend (`VulcanoAgentAcademyService.ts`) e nos crachás flutuantes 3D (`RobotCharacter3D.tsx`, `ArenaRobotCharacter3D.tsx`, `SimsHumanCharacter3D.tsx`).
- **4º Cenário `3D Estúdio Sims` (Humanos Estilizados & Loft Arquitetônico):**
  - [SimsHumanCharacter3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/SimsHumanCharacter3D.tsx): 9 personagens humanos estilizados em 3D (aparência, cabelos, roupas, acessórios, postura sentada/em pé e animações ao vivo) sem dependências externas.
  - [SimsStudioEnvironment3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/SimsStudioEnvironment3D.tsx): loft arquitetônico ensolarado (golden hour) com piso carvalho/cimento queimado, janelas panorâmicas com skyline, áreas de trabalho clicáveis, copa/lounge e 28 `THREE.CanvasTexture` 100% procedurais (CSP-safe, zero CDN, `.dispose()` completo).
  - [simsNavGrid.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/simsNavGrid.ts), [navGrid.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/navGrid.ts), [crowdSim.ts](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/crowdSim.ts), [OfficeCameraControllers.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/OfficeCameraControllers.tsx), [VulcanoLiveOffice3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/VulcanoLiveOffice3D.tsx) & [VulcanoIsometricOffice.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoIsometricOffice.tsx): variante `'SIMS_STUDIO'` integrada com navegação A*, caminhada em 1ª pessoa (`WASD`), câmera `Visão Estúdio` e 4º botão seletor `3D Estúdio Sims`.

### Verificação & Imagens GHCR
- CSP Audit: `0` URLs externas (`http://`/`https://`), `0` Drei `<Text>`, `0` `<Environment>`, `28/28` `CanvasTexture`s com `.dispose()`.
- `WEB_TSC=0`, `API_TSC=0`, Vitest (`vulcanoAgentAcademy.test.ts`): `10/10` passando, `WEB_BUILD=0` (Next.js 16.3.3 Turbopack, `39/39` páginas).
- `WORKTREE_CLEANED=OK`.
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.76` (+ `:latest`) — `sha256:1e36aa8fd497de19ffde59ae4dea88408feff5f6b63d07612bf6b20eaac75abe`
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.76` (+ `:latest`) — `sha256:27bcbfa2fa6f23bb70399d2cb928ee27eded8f308dfbb314cfeb37ff2096f2cf`

---

## 2026-12-31 — Modo Tela Cheia (Fullscreen) em Todos os 4 Cenários (`ZapSender v3.8.77`)

- **origem:** Antigravity
- **tags:** `[zapsender, vulcano, office-3d, fullscreen, diorama, release]`
- **commit:** `316c2a3` (tag `v3.8.77`, push em `origin/main` + GHCR)

### O que foi entregue
- **[VulcanoLiveOffice3D.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/office3d/VulcanoLiveOffice3D.tsx):**
  - Props `isFullscreen` e `onToggleFullscreen`, expandindo o `<Canvas>` WebGL para `100%` da viewport (`w-full h-full rounded-none`) com disparo automático de `resize` (imediato via `requestAnimationFrame` + `120ms`).
  - Botão **`Tela Cheia`** / **`Sair Tela Cheia`** integrado na barra HUD superior ao lado do botão de reset da visão.
- **[VulcanoIsometricOffice.tsx](file:///e:/ZapSender/apps/web/src/components/video-clipping/VulcanoIsometricOffice.tsx):**
  - Fullscreen nativo via Fullscreen API (`requestFullscreen` / `webkitRequestFullscreen` / `exitFullscreen`) com fallback CSS automático (`fixed inset-0 z-[9990] w-screen h-screen`) e sincronização de `fullscreenchange` / `ESC` (respeitando `e.defaultPrevented` para o `ESC` do modo `WASD`).
  - Botão **`Tela Cheia`** na barra principal e botão flutuante sobre o **`Diorama 2.5D`**, além de **barra superior compacta em tela cheia** para alternar entre **`3D Executivo`**, **`3D Cyber Arena`**, **`3D Estúdio Sims`**, **`Diorama 2.5D`**, **`WORK`/`CAFE`** e **`Sair Tela Cheia (ESC)`** sem sair do modo.
  - Helpers `openRoomInspector` e `openCafeInspector`: ao clicar em uma sala/zona durante o fullscreen nativo, sai automaticamente do Top Layer do navegador antes de abrir o modal de inspeção.

### Verificação & Imagens GHCR
- `WEB_TSC=0`, `API_TSC=0`, `WEB_BUILD=0` (Next.js 16.3.3 Turbopack, `39/39` páginas).
- `WORKTREE_CLEANED=OK`.
- `ghcr.io/alexbuzatto/zapsender-web:v3.8.77` (+ `:latest`) — `sha256:b9ba7c33c5a1479978bd3646cdb807730b7e201d9600ca8dba693cfe64cb7c11`
- `ghcr.io/alexbuzatto/zapsender-api:v3.8.77` (+ `:latest`) — `sha256:c8714cd1d0834e956605a380e47f42a5129805e872ea5a6fc04af84b4598fb37`
- `portainer-stack-riquest.yml` (local) atualizado para `:v3.8.77`.


## Release v3.8.78 — Agente Íris Anti-Embate & ❤️ + Escritório 3D Vivo (Sala de Reuniões Real com IA, Sala de Jogos, Descanso Automático e Bate-Papo Dinâmico)
- **Data:** 2026-12-31
- **Commit / Tag:** `01db391` / `v3.8.78`
- **Agente Íris (`VulcanoAutonomousAgentService.ts` + UI):**
  - Reações mínimas `LIKED_ONLY` agora incluem coração (`❤️`) em todos os tons de vídeo (compensando a limitação oficial da YouTube Data API v3, que não expõe endpoint nativo para curtir nem dar creator heart em comentários).
  - Nova ação **`IGNORED_CRITICISM`** para críticas, provocações, ironias e debates combativos: **nunca responde, nunca concorda automaticamente, nunca manda ❤️/emoji e nunca oculta/censura** (apenas ignora em silêncio e registra em `processedCommentIds` sem gastar cota).
  - Prompt e fallback determinístico blindados (inclusive para perguntas retóricas críticas com `?`).
  - UI do modal da Comunidade atualizada com badge `🧘 Sem Embate (Crítica Ignorada)` e contador `ignoredCriticismCount`.
- **Reunião Estratégica Real com IA (`VulcanoStrategyMeetingService.ts` + rotas `GET/POST /api/video/vulcano/strategy-meeting`):**
  - Reúne métricas reais (demandas ativas, fila, cotas diárias, top vídeo/views, horários de pico e bloqueios), faz 1 chamada leve à cascata de IA (com fallback determinístico rico) e gera conversa entre **Vulcano, Atena, Apolo, Têmis e Orion** + decisões táticas persistidas em `vulcano-strategy-meetings.json` (janela visual ativa de 75s + cooldown periódico de 4h).
- **Escritório 3D Vivo em 3 Estados (`WORK` ↔ `MEETING` ↔ `CAFE`):**
  - Descanso automático corrigido em `VulcanoIsometricOffice.tsx`: quando não há ciclo/corte rodando e os buffers já estão abastecidos ou cota do dia atingida, todos os agentes ociosos — **inclusive Vulcano e Hermes** — vão descansar/jogar e voltam na hora se um ciclo iniciar.
  - Novo `officeBanterEngine.ts` (zero tokens) gerando conversas vivas nos balões 3D e no painel direito do modo `CAFE`, misturando dados reais do canal com resenha de café/ping-pong/fliperama.
  - No **`3D Estúdio Sims`**: nova **Sala de Reuniões Estratégica** envidraçada (mesa de conferência, 5 cadeiras para o conselho, telão animado `boardroomScreen`) e **Sala de Jogos** (mesa de ping-pong com bolinha laranja quicando, fliperama retrô neon `arcadeScreen`, console TV `gamingTvScreen` + pufe), mais animações humanas dedicadas (`meeting`, `pingpong`, `arcade`, `gaming`) e raquete/controle 3D.
  - Todos os 3 mundos WebGL 3D receberam `REUNIÃO`, `JOGOS` (no Sims), botões `[WORK]`, `[MEETING]`, `[CAFE]`, `Convocar Reunião (IA)` e modo `Auto` (inclusive em Tela Cheia).
- **Verificações:** `API_TSC=0`, `WEB_TSC=0`, Vitest `28/28` (4 suites), `WEB_BUILD=0` (`39/39` rotas), `0` violações de CSP.


## Release v3.8.79 — Mesa de Reunião Completa para Todos os 9 Agentes (incluindo Hermes)
- **Data:** 2026-12-31
- Ampliada a Sala de Reuniões do `3D Estúdio Sims` (`4.2m × 1.2m`, divisória norte `6.0m`, telão `3.35m × 1.4m`, tapete `6.4m × 4.2m`) com **9 cadeiras dedicadas** (Vulcano na cabeceira + 4 no lado norte incluindo **Hermes** + 4 no lado sul).
- Adicionados 4 POIs extras (`holo-6..9`) em `EXECUTIVE_CHIBI` e `CYBER_ARENA` para comportar os 9 agentes também nesses cenários.
- `crowdSim.ts` agora leva todos os 8 especialistas ociosos + **Hermes** para a mesa de reunião e conta `hermes` no indicador `em reunião`.
- `SimsHumanCharacter3D.tsx`: Hermes só segura tablet/pose de entrega quando está em `idle`/`deliver` ou carregando pacote, ficando natural sentado na reunião, no café e nos jogos.
- `VulcanoStrategyMeetingService.ts` e `VulcanoAgentWarRoom.tsx` expandidos para aceitar os 9 `speakerCode`s (`director`, `algorithm`, `copywriter`, `compliance`, `scout`, `supoclip`, `community`, `publisher`, `hermes`).
- Verificações: `API_TSC=0`, `WEB_TSC=0`, Vitest `13/13`, `WEB_BUILD=0` (`39/39` rotas).


## Release v3.8.80 — Limite Global de 1 Download Simultâneo no SupoClip + Cadência Anti-Rajada (12s)
- **Data:** 2027-01-01
- **Motivo:** logs reais da VPS mostraram 3 downloads disparando no mesmo segundo (`04:24:46`), acelerando bloqueio anti-bot do YouTube (`Sign in to confirm you're not a bot`) mesmo com `supoclip_pot_provider` (`bgutil 2.0.2`) saudável.
- **`SupoClipIntegrationService.ts`:** fila global serializada (`runSerializedTaskDispatch`) + verificação remota de tarefas em `pending`/`downloading`/`queued` (`waitForRemoteDownloadSlot`, padrão `SUPOCLIP_MAX_CONCURRENT_DOWNLOADS=1`) + intervalo mínimo de `12s` (`SUPOCLIP_CREATE_TASK_MIN_INTERVAL_MS=12000`) antes de cada `POST /tasks/`.
- **`vulcanoAutonomousScheduler.ts`:** trocado `Promise.allSettled` por execução sequencial estrita (`for`), com `break` assim que 1 demanda conclui com sucesso ou fica renderizando no SupoClip (mantendo rotação imediata em falha).
- **`VulcanoAutonomousAgentService.ts`:** `MAX_PARALLEL_CYCLES` e `maxSupoClipPrefillConcurrency` padrão alterados para `1`, e `preFillDemandBuffersInParallel`/`triggerParallelCycles` executados sequencialmente.
- **Testes:** nova suite `supoClipThrottle.test.ts` (3/3); total `21/21` testes passando, `API_TSC=0`, `WEB_TSC=0`, `WEB_BUILD=0` (`39/39` rotas).
