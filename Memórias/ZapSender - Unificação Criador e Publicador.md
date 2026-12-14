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
