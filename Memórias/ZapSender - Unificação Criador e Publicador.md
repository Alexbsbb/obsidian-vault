---
tags: [memoria, zapsender, arquitetura, otimizacao, content-creator, publicador, vulcano]
data: 2026-12-14
origem: Antigravity
---

# 🧹 ZapSender — Otimização & Unificação do Hub Criador e Publicador

## 🎯 Decisão Arquitetural
Eliminação de redundâncias visuais e funcionais entre o antigo menu `/posts` (Publicador Multicanal) e as 5 abas isoladas de criação de texto em `/content-creator` que competiam com o **Escritório do Vulcano** e o **SupoClip**.

## 🔄 O Que Mudou
1. **Menu Lateral Enxuto (`apps/web/src/config/menus.ts`):**
   - Removido o item duplicado `/posts` (`Publicador Multicanal`).
   - Consolidado sob **Criador & Publicador (IA)** (`/content-creator`).
   - `/posts` (`apps/web/src/app/(dashboard)/posts/page.tsx`) foi convertido em redirecionamento suave para `/content-creator?tab=publisher`.
2. **Hub `/content-creator` com 3 Abas Sem Sobreposição:**
   - **🌋 Sala do Vulcano:** Orquestrador autônomo de vídeos 9:16 + SupoClip.
   - **🎬 SupoClip Vídeos PRO:** Estúdio manual de cortes virais.
   - **📤 Publicador & Posts IA (`UnifiedPublisherStudio.tsx`):** Unifica o compositor manual/IA (*Minha Ideia*, *Link/Notícia Web*, *Tropicalizar Gringo* e *Lote em sequência*), geração de imagem IA (`ImageGenerationService` / `VulcanoArtDirectorService`), agendamento recorrente e a fila/histórico `OmnichannelPost` (Status WhatsApp, Telegram, n8n e redes).
3. **Limpeza e Reaproveitamento no Backend:**
   - Removido o radar estático `CURATED_TRENDS_RADAR`, `generateTrendPost` e a rota `GET /api/content-creator/trends` (`contentCreatorService.ts` / `routes/contentCreator.ts`).
   - Removida a ponte simulada via `localStorage` (`sendToVulcanoPipeline`).
   - Exposto `ContentCreatorService.fetchLiveNewsSignals()` (Google News RSS) e integrado diretamente ao `VulcanoEditorialCuratorService.proposeNextTheme()` para alimentar o Curador Editorial do Vulcano com notícias reais em tempo real.
   - Motor backend `OmnichannelService` (`/api/omnichannel/posts`) preservado intacto por ser a engine de disparo compartilhada com o Vulcano.

---

## 🧹 Reestruturação Completa de Menus & Módulos (Fases 1–4)

Seguindo decisão arquitetural para eliminar redundâncias, módulos órfãos e integrações nativas substituídas por Webhooks/API:

1. **Remoções e Redirecionamentos (`apps/web/src/config/menus.ts`, `apps/api/src/index.ts`):**
   - **Removido `/broadcast-lists`** (rotas `broadcastLists.ts`, worker `broadcastScheduleWorker.ts`, ação pública em `v1/publicV1.ts` e ações no Vulcano); `/broadcast-lists` agora redireciona para `/campaigns`.
   - **Removido `typebot`** (rotas `typebot.ts`, `services/typebot/`, hooks no `directMessageRouter.ts` e `knowledge/settings.ts`); mantidos `/agents` e `/campaigns/interactive` (Flow Builder).
   - **Removidos `/scheduling`, `email.ts`, Chatwoot e Perfex nativos** (`routes/scheduling.ts`, `services/scheduling/`, `routes/email.ts`, `services/email/`, `routes/integrations.ts`, `services/integrations/`, aba CRMs de `/integrations`, botões quebrados de `/contacts`, nós do Flow Builder e ação `CREATE_APPOINTMENT` do copilot).
   - **Unificados Webhooks e Recovery:** legado `/webhooks` redireciona para `/api-keys` (**API Keys & Webhooks**); `/recovery` integrado diretamente aos `inbound-webhooks` (Kiwify, Hotmart, Eduzz, Braip) com modal de edição funcional.
   - **Mantido `/vulcano-settings`** no menu lateral para futura comercialização em planos individuais do Vulcano.
   - **Tabelas do `prisma/schema.prisma` preservadas intactas** para manter compatibilidade sem drift com Postgres de produção.

2. **Conclusões & Correções Aplicadas nos Módulos Mantidos:**
   - **Flow Builder (`/campaigns/interactive`):** corrigido `flowDispatch.ts` (`JSON.parse(campaign.graph)`), suporte a nós `delay`, configuração de `trigger` (`triggerKeywords`, `groupId`, `numbers`) e disparo automático de fluxos `RUNNING` no `flowEngine.ts`.
   - **Campanhas (`/campaigns` & `/campaigns/new`):** suporte a modo `STATUS` (`status@broadcast`), `{{telefone}}` / `{telefone}`, `block.delayAfterSeconds`, filtros `PAUSED`/`FAILED`, retry de blocos JSON em `reports.ts` e seletor **Carregar Template**.
   - **Envio Rápido (`/send` & `routes/send.ts`):** seletor **Carregar Template**, lista rápida de `instanceContacts`, envio das flags `useAI`/`aiProviderId`/`aiPrompt` e gravação de `MessageLog` no envio para Status (`/send/status`).
   - **Templates (`/templates`), Agentes (`/agents`), Omnichannel (`/omnichannel`), Ajuda (`/help`), Seed de Planos (`seedPlans.ts`) e Cérebro do Vulcano (`knowledge/*`, `vulcanoBrainService.ts`, `vulcano_brain_config.json`)** alinhados à arquitetura enxuta.
