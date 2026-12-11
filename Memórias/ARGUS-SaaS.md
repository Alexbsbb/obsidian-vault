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
  - `url-scanner.ts`: Headers (CSP, HSTS, X-Frame-Options, X-Content-Type-Options), CORS, flags de cookies (`HttpOnly`, `Secure`, `SameSite`), rotas sensíveis (`.env`, `.git/config`, `/swagger`, `/api-docs`, `/openapi.json`, `/graphql`), vazamento de segredos em HTML/JS e acesso não autenticado em `/api/*`.
  - `folder-scanner.ts`: Segredos hardcoded, `.env`, strings de conexão e regras inseguras para Electron, Tauri, Node/Next/Express, Python e SQLite.
  - `skills/`: Registro extensível (`types.ts`, `registry.ts`, `README.md`) preparado para integrações futuras via MCP ou CLI.
- **Geração de Prompts (`src/lib/ai/`):**
  - Schema JSON estrito validado por Zod (`schema.ts`) com fallback determinístico (`LOCAL_ENGINE`) caso não haja chave configurada ou ocorra erro na LLM.

## Comandos Principais

```powershell
cd e:\Argus
npm run dev        # Desenvolvimento
npm run build      # Build de produção
npm run start      # Servidor de produção
npm run db:migrate # Migrations Prisma
npm run db:seed    # Seed Super Admin
```
