---
tags: [memoria, zapsender, instancias, whatsapp, cascata, webhooks, arquitetura]
data: 2026-12-09
origem: Antigravity
---

# ZapSender — Ciclo de Vida, Cascata e Sincronização Bidirecional de Instâncias

## Problema Resolvido
- A exclusão de instâncias WhatsApp no menu **Instâncias & Provedores** falhava com erro `500` devido a foreign keys `RESTRICT` em `Campaign.instanceId` e `MessageLog.instanceId`, além de não executar logout/remoção na API externa nem sincronizar desconexões/exclusões no sentido inverso (API → ZapSender).

## Decisões Arquiteturais Adotadas
1. **Banco & Cascata (Opção A — Preservação de Histórico):**
   - `Campaign.instanceId` e `MessageLog.instanceId` alterados para opcionais (`String?`) com `onDelete: SetNull` na migration `prisma/migrations/20261203030000_instance_set_null_cascade/migration.sql`.
   - `InstanceLifecycleService.deleteInstanceCascade` pausa campanhas `RUNNING`/`SCHEDULED` exclusivas, remove a instância de `Campaign.instanceIds` e `ChipWarmerConfig.instanceIdsJson`, desativa ou exclui `WhatsAppGroupConfig`/`WhatsAppCommunity` conforme escolha do usuário, desativa `TypebotConfig`, encerra `TypebotSession` ativas e preserva `LiveChatTicket` e `MessageLog` sem travar em FKs.
2. **Regras Individuais por Provedor (`adapter.interface.ts` + `providerCapabilities.ts`):**
   - `EVOLUTION_GO`: `disconnect()` via `/instance/disconnect` (fallback `/instance/logout`), `deleteInstance()` resolve UUID via `GET /instance/all` (`GlobalApiKey`) e chama `DELETE /instance/delete/{id}`.
   - `EVOLUTION`: `DELETE /instance/logout/{name}` + `DELETE /instance/delete/{name}` + webhooks assinando `CONNECTION_UPDATE`, `LOGOUT_INSTANCE`, `REMOVE_INSTANCE`.
   - `WAHA`: `POST /api/sessions/{session}/logout` + `stop` + `DELETE /api/sessions/{session}` + webhook `session.status`.
   - `WPPCONNECT`: `logout-session` + `close-session` + `clear-session-data` + webhook configurado no `start-session`.
   - `ZAPI`: apenas `GET /disconnect` (OFF na API; cancelamento da assinatura no painel Z-API) + `PUT /update-disconnect` e `PUT /update-connect`.
   - `QUEPASA`: `disconnect()` best-effort multi-versão.
   - `META_CLOUD`: por padrão apenas desvincula localmente preservando o número na Meta; `/deregister` somente mediante confirmação explícita (`deregisterMeta: true`).
   - `WEBHOOK_GENERIC`: gerenciamento apenas local.
   - Respostas `404`/ausência são tratadas com idempotência e falhas de rede na API externa nunca bloqueiam a remoção local.
3. **Sincronização Vice-Versa (API → ZapSender):**
   - Webhook em tempo real (`instanceStatusWebhook.ts` integrado em `routes/webhooks.ts`) emitindo eventos Socket.io `instance:status` via `instanceStatusEvents.ts`, incluindo todos os eventos nativos da Evolution Go (`Connected`, `PairSuccess`, `LoggedOut`, `ConnectFailure`, `TemporaryBan`, `StreamReplaced`, `QRCode`, `QRTimeout`).
   - Reconciliador periódico a cada **60s** + disparo inicial 10s após o boot (`instanceSyncWorker.ts`) e sync silencioso ao abrir `/integrations`. Para `EVOLUTION_GO`, consulta `/instance/all` e confirma ao vivo `/instance/status` exigindo `Connected && LoggedIn` e extraindo `myJid`/`jid`.
4. **Estabilidade de Sessão na Evolution Go (`evolution-go-patched`):**
   - `CONNECT_ON_STARTUP` padrão alterado para `"true"` em `pkg/config/config.go` e `ShutdownAll()` no `SIGTERM` (`cmd/evolution-go/main.go`) para desconectar WebSockets sem marcar `connected = false` no PostgreSQL durante atualizações de container.
   - `ConnectOnStartup` usa `GetAllReconnectableInstances` (reconecta todas as sessões com `jid` válido que não estejam em `LoggedOut`/`ManualDisconnect`/`SessionNotFound`), compartilha um único `sqlstore.Container` e faz retry com backoff (3s/8s/15s), pulando loop de QR se `deviceStore == nil` no boot.
   - `EnableAutoReconnect = true` com watchdog com backoff (15s/30s/60s) no `events.Disconnected`, proteção por `sync.RWMutex`, tratamento de `KeepAliveTimeout`/`KeepAliveRestored`, encerramento limpo de `StreamReplaced` e `LoggedOut`, preservação de `Webhook`/`Events` no `POST /instance/connect`, `StopClient` dedicado para `Disconnect`/`Logout` e exportação de `MyJid`/`Jid` no `StatusStruct` e `/instance/all`.
   - **Checklist Portainer (`evolution-go`):** garantir `CONNECT_ON_STARTUP=true` e `update_config.order: stop-first` para evitar `StreamReplaced` entre container antigo e novo.
   - **Nota de Deploy:** mudanças em `evolution-go-patched` exigem rebuild e redeploy do container/serviço da Evolution Go junto ao ZapSender (`ghcr.io/alexbuzatto/evolution-go:v0.7.3-zapsender`).
5. **Trava de Identidade do Número (`PHONE_MISMATCH`):**
   - `instanceIdentity.ts` vincula `config.expectedPhoneNumber` no primeiro pareamento (comparando dígitos e 9º dígito BR via `phonesMatch`).
   - Se a API externa conectar com um número diferente do registrado no ZapSender, o sistema trava o status em `PHONE_MISMATCH` (nunca exibe `CONNECTED`), pausa campanhas exclusivas, bloqueia `sendMessage` centralmente na `WhatsAppAdapterFactory` e rotas de envio, e oferece ações explícitas no painel: **Assumir novo número** (`POST /api/instances/:id/accept-phone`) e **Reconectar original** (`POST /api/instances/:id/reconnect-original`).
   - Socket.IO do frontend (`integrations/page.tsx` e `campaigns/[id]/page.tsx`) corrigido para ler `NEXT_PUBLIC_SOCKET_URL || NEXT_PUBLIC_WS_URL || window.location.origin`.
