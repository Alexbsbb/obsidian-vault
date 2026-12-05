---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - skills/provedores-llm
  - hermes-forge
---

# 🛠️ Skill: [[FreeLLMAPI - Providers]]

> **Descrição:** Referência rápida sobre provedores gratuitos compatíveis com FreeLLMAPI e suas chaves.

## 📋 Provedores Principais

### Groq
- **Chave:** `gsk_...` (grátis no signup)
- **Modelos Top:** Llama 3.3 70B, Llama 3.1 8B, Gemma 2 9B
- **Quota:** ~10K tokens/min, 100K tokens/dia
- **Velocidade:** Muito rápido (milissegundos)

### Google Gemini
- **Chave:** `AIza...` (Google AI Studio)
- **Modelos Top:** Gemini 2.5 Flash, Gemini 3.0 Flash
- **Quota:** ~150M tokens/mês
- **Vantagem:** Flash é rápido e generoso

### HuggingFace
- **Chave:** `hf_...` (grátis)
- **Modelos:** Iniciados com `openrouter/`
- **Quota:** Varia por modelo
- **Dica:** Use `model=meta-llama/Llama-3.3-70B`

### OpenRouter
- **Chave:** `sk-or-...` (grátis)
- **Modelos:** wide variety incluindo DeepSeek, Qwen, etc.
- **Quota:** ~100K tokens/dia por provedor

### Ollama (Local)
- **Chave:** Nenhuma (local)
- **Modelos:** Llama, CodeLlama, Starliner, etc.
- **Uso:** `npx freellmapi keys add custom` → `http://localhost:11434/v1`
- **Vantagem:** Zero latência de rede

## 🔧 Como Adicionar uma Chave

1. Via Dashboard: `http://localhost:3001` → **Keys** → **Add Key**
2. Via CLI: `npx freellmapi keys add groq --key gsk_...`
3. Via Config JSON:

```json
{
  "keys": [
    {"platform": "groq", "key": "gsk_...", "label": "main"},
    {"platform": "google", "key": "AIza...", "enabled": true}
  ]
}
```

## 📊 Quotas Mensais Estimadas (grátis)

| Provedor | Tokens/Mês | Melhor para |
|----------|------------|-------------|
| Google Gemini | ~150M | Conversação geral |
| Groq | ~100K/dia | Código, rápido |
| HuggingFace | ~30K/dia | Experimentação |
| OpenRouter | ~100K/dia | Modelos específicos |
| Ollama local | Ilimitado | Desenvolvimento |

---
_Veja também: [[FreeLLMAPI]] para uso completo_