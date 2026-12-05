---
tags: [zapsender, tiktok, oauth, omnichannel, sandbox]
data: 2026-12-04
origem: Antigravity
---

# ZapSender — Reconfiguração da API do TikTok (Content Posting API v2)

## Diagnóstico
- No TikTok Developer Portal (`App Riquest`, ID `7702893426417551381`), a versão **Production** encontra-se com status **`In review`** (cliente ainda não auditado, sujeito a `unaudited_client_can_only_post_to_private_accounts` em postagens públicas).
- No ZapSender (`https://zapsender.riquest.com.br/omnichannel`), o canal do TikTok estava sem credenciais e sem tokens salvos (`Não configurado`).
- No backend (`apps/api/src/services/omnichannel/omnichannelService.ts`):
  - `testConnection` fazia fallback para `/v2/user/info/` solicitando o campo `username` (que exige `user.info.profile`), falhando caso apenas `user.info.basic` esteja habilitado.
  - `dispatchTikTokPost` tentava `SELF_ONLY` após `unaudited_client`/`private`, mas não fazia fallback para `INBOX_DRAFT` (`video.upload`) se `SELF_ONLY` retornasse `scope_not_authorized` ou `unaudited_client`.

## Ações Realizadas
1. **Correção no backend (`v3.8.22` — commit `886f105`):**
   - `testConnection`: fallback adicional em `/v2/user/info/` sem o campo `username` (`open_id,union_id,avatar_url,display_name`).
   - `dispatchTikTokPost`: fallback encadeado de `initDirectPost('SELF_ONLY')` para `initInboxDraft()` em `scope_not_authorized` / `unaudited_client`.
   - Validado com `tsc --noEmit` e `vitest` (`15/15` testes passando em `src/services/omnichannel/__tests__`).
2. **Reconfiguração OAuth 2.0 no ZapSender (Ambiente Sandbox `Sandbox-Riquest`):**
   - Credenciais Sandbox (`sbaw...htum`) conectadas via OAuth 2.0 (`user.info.basic`, `video.publish`, `video.upload`) com Redirect URI `https://zapsender.riquest.com.br/omnichannel`.
   - Conta conectada: `Alex` (`@alex.b.sarmento`) com `Modo de Envio: Publicação Direta no Feed (video.publish)` e `Privacidade Padrão: Somente Eu (Sandbox / Privado)` (`SELF_ONLY`).
   - Duplicata removida e botão **Testar** validado com HTTP 200 (`TikTok Oficial Conectado! Conta: @alex.b.sarmento`).

## Próximo Passo Futuro (quando Production for aprovado)
- Assim que o app `Riquest` sair de `In review` para aprovado em Production no TikTok Developer Portal, basta trocar Client Key/Secret para as credenciais de Production, refazer a autorização OAuth 2.0 em `/omnichannel` e alterar a privacidade padrão para `Público para Todos`.
