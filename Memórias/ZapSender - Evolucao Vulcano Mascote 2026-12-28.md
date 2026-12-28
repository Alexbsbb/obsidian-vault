---
tags:
  - zapsender
  - vulcano
  - copiloto
  - mascote
  - arquitetura
data: 2026-12-28
origem: Antigravity
---

# Evolução do Vulcano Mascote — Conhecimento Total, Perguntas Inteligentes e Execução Real

## Problema Resolvido
No teste do usuário no chat do mascote (`ZapAICopilot`), ao pedir para criar uma demanda no **Criador & Publicador** (Esportes, "Zagadlo", palavras-chave de futebol/Zagallo), o Vulcano confundiu demanda de vídeo com campanha de WhatsApp e perguntou *"Qual grupo de contatos deve receber a demanda?"*, além de citar nomes internos de ações em inglês (`Auto Clip Video`, `Detect Viral Clips`) e sugerir "Grupo Monitorado" para respostas ao Status do WhatsApp.

## Causas Raiz Corrigidas
1. **Ações ausentes em `apps/api/src/services/ai/vulcanoActions.ts`**:
   - Adicionadas ações para a **Sala do Vulcano** (`list_video_demands`, `list_connected_social_accounts`, `create_video_demand`, `update_video_demand`, `get_vulcano_war_room_status`, `trigger_vulcano_cycle`, `toggle_vulcano_autopilot`), **Publicador & Posts IA** (`list_social_posts`, `generate_social_post_draft`, `create_social_post`) e demais módulos (`list_templates`, `list_flows`, `list_ai_agents`, `toggle_ai_agent`, `pause_campaign`, `list_warmers`, `validate_phone_numbers`).
   - Normalizadores resilientes em PT-BR (`normalizeDemandCategory`, `normalizePublishPlatforms`, `normalizeVideoFormat`, `normalizeCaptionStyle`, `normalizeSliceMode`, `normalizeScheduleMode`, `normalizeDurationRange`, `toStringArray`, `resolveSocialAccounts`, `buildFallbackDirectorBriefing`).
   - `assertOwnedIds` estendido para validar `targetAccountIds` / `targetAccountId`.
   - `pause_campaign` protegido com timeout de 1500ms na consulta ao Bull/Redis (`campaignQueue.getJob`).
2. **Bug de case-sensitivity em `actionsForModule()`**:
   - Corrigida comparação case-insensitive e padronizados todos os `modules` para MAIÚSCULAS (`VIDEO_CLIPPING`, `CONTENT_CREATOR`, `OMNICHANNEL`).
3. **Conhecimento modular e pré-carregamento por intenção**:
   - `apps/api/src/services/ai/knowledge/channels.ts`: `CONTENT_CREATOR` detalhando todas as 3 abas, todos os campos da Demanda da Sala do Vulcano e separação explícita vs Campanha em Massa; `OMNICHANNEL` atualizado.
   - `apps/api/src/services/ai/knowledge/core.ts`: estratégias de **Status do WhatsApp** corrigidas (nunca Grupo Monitorado).
   - `apps/api/src/services/ai/knowledge/index.ts`: adicionada `inferModulesFromMessage()` (tolerante a acentos e erros comuns de digitação como `criadro`, `palabras chabes`).
4. **Cérebro, contexto e confirmações**:
   - `apps/api/src/services/ai/vulcanoBrainService.ts` e `apps/api/vulcano_brain_config.json`: protocolo *Entender → Conferir → Perguntar o que falta (com padrões recomendados, palavras-chave otimizadas e Briefing do Diretor) → Executar certo*, confirmação de typos em nomes próprios, proibição de vazar nomes técnicos em inglês e separação rígida entre módulos.
   - `apps/api/src/services/ai/agentCopilotService.ts`: pré-carrega módulos inferidos da mensagem, expande histórico para 10 turnos e inclui contas sociais, demandas de vídeo (`VulcanoDemandService.peekDemands`, somente leitura) e agentes de IA em `userContextSummary`.
   - `apps/api/src/services/ai/vulcanoAgent.ts`: `isImperative()` reconhece confirmações naturais (`confirmo`, `pode criar`, `fechado`, `aprovo`, etc.).
5. **Frontend e refresh em tempo real**:
   - `apps/web/src/components/ai-copilot/ZapAICopilot.tsx`: novos eventos em `REFRESH_EVENTS`, prévia resumida dos parâmetros nos cards `pending` antes de confirmar, e boas-vindas / quick actions atualizadas.
   - `apps/web/src/components/video-clipping/VulcanoAgentWarRoom.tsx` (`vulcano:demands:refresh`) e `apps/web/src/components/content-creator/UnifiedPublisherStudio.tsx` (`omnichannel:posts:refresh`).

## Verificação
- `vulcanoAgent.test.ts`: **20/20 passaram** (incluindo `create_video_demand`, `update_video_demand`, segurança `targetAccountIds`, `actionsForModule`, `inferModulesFromMessage` com o texto real do usuário, `isImperative`, `list_templates`, `list_ai_agents`, `list_connected_social_accounts`, `pause_campaign`).
- `apps/api` `npm run build`: **exit 0** (sem erros TS).
- `apps/web` `npx tsc --noEmit`: **exit 0** (sem erros TS).
- Suíte completa `apps/api` `npm test`: **549/555 passaram** (6 falhas pré-existentes fora do escopo em `vulcanoAntiDuplication.test.ts`, `vulcanoFailureAndRotation.test.ts` e `vulcanoCampaignTelegramNotification.test.ts`; todas corrigidas na parte de `vulcanoAgent.test.ts`).
