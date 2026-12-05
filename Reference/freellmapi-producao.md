---
type: reference
tags:
  - reference/freellmapi
  - producao
---

# 🚀 FreeLLMAPI Produção - riquest.com.br

## 📍 Informações do Seu Endpoint

**URL:** https://freellmapi.riquest.com.br/
**Status:** Online ✅
**Autenticação:** Dashboard/login protegido

## 🔧 Configuração de Agentes

Para usar seu FreeLLMAPI em produção com os agentes:

### Hermes Agent
```bash
npx freellmapi setup-hermes \
  --url https://freellmapi.riquest.com.br \
  --api-key <sua-chave-unificada>
```

### Claude Code
```bash
npx freellmapi setup-claude \
  --url https://freellmapi.riquest.com.br \
  --api-key <sua-chave-unificada>
```

### Codex CLI
```bash
npx freellmapi setup-codex \
  --url https://freellmapi.riquest.com.br \
  --api-key <sua-chave-unificada>
```

## 📊 Endpoints Disponíveis

| Endpoint | Uso |
|----------|-----|
| `https://freellmapi.riquest.com.br/v1/chat/completions` | Chat principal |
| `https://freellmapi.riquest.com.br/v1/models` | Listar modelos (requer auth) |
| `https://freellmapi.riquest.com.br/v1/docs` | Documentação OpenAPI |

## 🔑 Onde Encontrar sua Chave

1. Acesse https://freellmapi.riquest.com.br/
2. Faça login
3. Na página **Keys**, clique em **Copy Key**
4. A chave começa com: `freellmapi-`

## 📈 Ações Recomendadas

1. **Verificar modelos disponíveis** - Dashboard → Models
2. **Adicionar provedores extras** - Dashboard → Keys → Add Key
3. **Ajustar routing** - Dashboard → Fallback Chain
4. **Monitorar analytics** - Dashboard → Analytics

---
_Primeiro acesso: 2026-04-21 | Última atualização: Automática via catalog feed_