---
type: reference
tags:
  - reference/freellmapi
  - quick-start
---

# 📚 FreeLLMAPI - Guia Rápido

## 🚀 Instalação em 1 minuto

```bash
# 1. Instalar
curl -fsSL https://freellmapi.co/install.sh | bash

# 2. Adicionar chaves no dashboard
http://localhost:3001
# Adicione chaves gratuitas de Groq, Google, HuggingFace etc.

# 3. Usar como OpenAI
from openai import OpenAI
client = OpenAI(base_url="http://localhost:3001/v1", api_key="freellmapi-...")
```

## 🎯 Modelos Recomendados (grátis!)

| Modelo | Fornecedor | Uso Ideal |
|--------|------------|-----------|
| gemini-2.5-flash | Google | Geração geral, rápido |
| llama-3.3-70b-versatile | Groq | Código, análise |
| deepseek-v3-33b | OpenRouter | Complexo |
| glm-4-flash | Z.ai | Flash rápido |

## 🔧 Comandos Úteis

```bash
# Setup para agentes
npx freellmapi setup-hermes --url http://localhost:3001 --api-key <key>
npx freellmapi setup-claude --url http://localhost:3001 --api-key <key>
npx freellmapi setup-codex --url http://localhost:3001 --api-key <key>

# Ver modelos prontos
curl "http://localhost:3001/v1/models?execution_status=ready" -H "Authorization: Bearer freellmapi-..."
```

## ⚡ Tips de Performance

1. Use `model="auto:fast"` para respostas rápidas
2. Use `model="auto:smart"` para tarefas complexas
3. Adicione chaves de múltiplos provedores para mais capacidade
4. O reset diário é no meio-dia UTC

## 📁 Arquivos Importantes

- **Config:** `~/.config/FreeLLMAPI/` (Linux)
- **DB:** `freeapi.db` (SQLite, criptografado)
- **Logs:** `logs/freeapi.log`

---
Veja também: [[FreeLLMAPI]] para detalhes completos