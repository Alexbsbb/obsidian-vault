---
tags: [memoria, zapsender, seguranca, appsec, headers, csp, hsts]
data: 2026-12-16
origem: Antigravity
---

# ZapSender — Refatoração de Segurança HTTP Headers & CSP

## Resumo das Correções (Ordem de Severidade)

1. **[ALTA] `Content-Security-Policy` (CSP):**
   - Implementado `buildContentSecurityPolicy` em `apps/web/src/lib/securityHeaders.ts` e `apps/web/src/proxy.ts` com `nonce` criptográfico por requisição (`script-src 'self' 'nonce-...' 'strict-dynamic'`), `default-src 'self'` e `object-src 'none'`.
   - `apps/web/src/app/layout.tsx` convertido para renderização dinâmica via `await connection()` (`next/server`) para propagação automática do `nonce` do Next.js nos scripts de hidratação.
   - `apps/api/src/middleware/securityHeaders.ts` aplica CSP restritiva em `/api/*` e `/uploads/*`; `/api/ai/google-oauth/callback` em `apps/api/src/routes/ai.ts` usa `nonce` por requisição no script de retorno OAuth.
2. **[ALTA] `Strict-Transport-Security` (HSTS):**
   - Configurado `max-age=31536000; includeSubDomains` em `next.config.ts`, `proxy.ts`, Express (`securityHeadersMiddleware`), Socket.io (`applySocketSecurityHeaders`) e Traefik (`portainer-stack-riquest.yml` e `docker-compose.swarm.riquest.yml`).
3. **[MÉDIA] `X-Frame-Options`:**
   - Configurado `X-Frame-Options: DENY` e diretiva CSP `frame-ancestors 'none'` em frontend, API e Traefik.
4. **[MÉDIA] `X-Content-Type-Options`:**
   - Configurado `X-Content-Type-Options: nosniff` em todas as respostas HTTP (Next.js, assets estáticos, Express, Socket.io e Traefik).
5. **[BAIXA] Headers de Endurecimento Modernos:**
   - Adicionados `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=(), usb=(), browsing-topics=()` e `Cross-Origin-Opener-Policy: same-origin`.
6. **[BAIXA] Remoção de `X-Powered-By`:**
   - Definido `poweredByHeader: false` em `apps/web/next.config.ts`, `app.disable('x-powered-by')` em `apps/api/src/index.ts`, remoção no Socket.io e limpeza no Traefik (`customResponseHeaders.X-Powered-By=`).

## Validação Executada

- `npm run typecheck`: aprovado (`apps/api` e `apps/web`).
- `npm run build --workspace=apps/api` e `npm run build --workspace=apps/web`: aprovados.
- `npx --workspace=apps/web eslint` nos arquivos modificados: aprovado.
- `vitest` dirigido de segurança (5 arquivos, 42 testes, incluindo `securityHeaders.test.ts`): todos aprovados.
- Validação HTTP ao vivo em `next start -p 3099` (`/`, `/login`, `/favicon.ico`): todos os 6 vetores confirmados corrigidos, com 13 tags `<script nonce="...">` sincronizadas com a CSP.
