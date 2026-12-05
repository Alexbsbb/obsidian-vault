---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - skills/api-routing
  - hermes-forge
---

# 🛠️ Skill: [[FreeLLMAPI]]

> **Descrição:** Gateway unificado que agrega 34 provedores e 635 endpoints gratuitos de LLM através de um endpoint compatível OpenAI (/v1), com routing inteligente e fallback automático.

## ⚡ Gatilhos de Ativação
- `npx freellmapi setup-*` - Configuração automática para agentes
- `http://localhost:3001` - API server local (ou seu domínio)
- `https://freellmapi.riquest.com.br/` - **Seu FreeLLMAPI em produção**
- `http://localhost:31415` - Dashboard admin

## 🧠 Base de Conhecimento
- **Conceito Chave:** FreeLLMAPI é um proxy que unifica ~7.4B tokens/mês de 34 provedores gratuitos (Groq, Google, HuggingFace, OpenRouter, Cerebras, Mistral, Cloudflare, NVIDIA, Ollama local) através de um único endpoint `/v1` compatível OpenAI
- **Restrições:** Não é para uso em produção (free tiers são provisórios), latência varia conforme quotas dos provedores, sem SLA, inteligência pode degradar no final do dia
- **Provedores Populares:** Groq, Google Gemini, HuggingFace, OpenRouter, Cerebras, Ollama (local), NVIDIA

## 📋 Passos de Execução

### 1. Instalação Rápida (Docker)
```bash
curl -fsSL https://freellmapi.co/install.sh | bash
```

### 2. Instalação Docker Compose
```bash
git clone https://github.com/tashfeenahmed/freellmapi.git
cd freellmapi
ENCRYPTION_KEY="$(openssl rand -hex 32)"
printf "ENCRYPTION_KEY=%s\nPORT=3001\n" "$ENCRYPTION_KEY" > .env
docker compose up -d
```

### 3. Configurar LAN (se precisa de acesso de outra máquina)
```bash
HOST_BIND=0.0.0.0 docker compose up -d
```

### 4. Adicionar Chaves dos Provedores
Acesse `http://localhost:3001` → página **Keys** → adicione suas chaves gratuitas

### 5. Usar como Cliente OpenAI
```python
from openai import OpenAI
client = OpenAI(
    base_url="http://localhost:3001/v1",
    api_key="freellmapi-your-unified-key"
)
resp = client.chat.completions.create(
    model="auto:fast",
    messages=[{"role": "user", "content": "Oi, teste!"}]
)
```

## 🎯 Personalização Avançada

### Routing Strategies (auto:*)
- `auto` - segue sua cadeia de fallback
- `auto:fast` - prioriza velocidade
- `auto:smart` - prioriza inteligência
- `auto:cheap` - economia
- `auto:reliable` - prioriza sucessos recentes
- `auto:balanced` - padrão

### Configuração Declarativa
```json
{
  "keys": [
    { "platform": "groq", "key": "gsk_...", "label": "main" },
    { "platform": "google", "key": "AIza...", "enabled": true }
  ],
  "customProviders": [
    {
      "baseUrl": "http://localhost:11434/v1",
      "label": "Ollama",
      "models": [
        { "model": "llama3.1:8b", "displayName": "Local Llama", "supportsTools": true }
      ]
    }
  ],
  "routing": { "strategy": "balanced" }
}
```

### Context Handoff (melhorar continuidade)
```env
FREELLMAPI_CONTEXT_HANDOFF=on_model_switch
```

## 🔧 Integração com Agentes de Código

### Como os Agentes Acessam
1. **CLI Setup:** `npx freellmapi setup-<agente> --url https://freellmapi.riquest.com.br --api-key <chave>`
2. **Manual:** `OPENAI_BASE_URL=https://freellmapi.riquest.com.br/v1` + `OPENAI_API_KEY=freellmapi-...`
3. **Formato:** Todos usam endpoint OpenAI compatível `/v1`

### Agentes Populares Com Configuração
```bash
# Configuração automática (mais simples)
npx freellmapi setup-claude --url https://freellmapi.riquest.com.br --api-key <chave>
npx freellmapi setup-hermes --url https://freellmapi.riquest.com.br --api-key <chave>
npx freellmapi setup-codex --url https://freellmapi.riquest.com.br --api-key <chave>
npx freellmapi setup-aider --url https://freellmapi.riquest.com.br --api-key <chave>
npx freellmapi setup-continue --url https://freellmapi.riquest.com.br --api-key <chave>
npx freellmapi setup-opencode --url https://freellmapi.riquest.com.br --api-key <chave>
```

### Sem Configuração Automática
```bash
# Variáveis de ambiente para qualquer agente OpenAI-compatible
export OPENAI_BASE_URL=https://freellmapi.riquest.com.br/v1
export OPENAI_API_KEY=freellmapi-sua-chave-aqui

# Exemplo: usar Aider sem setup
aider --model auto:fast

# Exemplo: usar Continue sem setup
continue
```

### Agentes Disponíveis (da sua tela)
| Agente | Uso | Comando |
|--------|-----|---------|
| **Claude Code** | Análise profunda | `setup-claude` |
| **Hermes Agent** | Minha própria autonomia | `setup-hermes` |
| **Codex CLI** | OpenAI oficial | `setup-codex` |
| **Aider** | Edição cooperativa | `setup-aider` |
| **Cline** | VS Code extension | `setup-cline` |
| **Continue** | Autocomplete | `setup-continue` |
| **OpenCode** | Standalone | `setup-opencode` |

## 📊 API Endpoints Principais

| Endpoint | Uso |
|----------|-----|
| `GET /v1/models` | Listar todos os modelos |
| `GET /v1/models?execution_status=ready` | Modelos prontos para uso |
| `POST /v1/chat/completions` | Chat principal |
| `GET /v1/docs` | Documentação OpenAPI interativa |
| `GET /api/free-tier` | Budget mensal dos free tiers |

## ✅ Status Atual (Testado Funcionando)

**Seu FreeLLMAPI:** https://freellmapi.riquest.com.br/

**Chave Testada:**
```
Bearer freellmapi-53aa5734498d366cd472e215106ed3d20b2d9670b26c0be9
```

**Modelos Disponíveis:**
- `auto` - roteamento inteligente
- `fusion` - síntese multi-modelo
- `claude-opus-4-5` - Claude Opus
- `claude-sonnet-4-5` - Claude Sonnet
- `glm-5.3` - GLM 5.3
- `qwen3.8-max` - Qwen 3.8B
- `gemini-3.8-flash` - Google Gemini

**Teste de Conexão:** ✅ HTTP 200 - Resposta gerada com sucesso

## 📁 Localização dos Dados

| Sistema | Localização |
|---------|-------------|
| Windows | `%APPDATA%\FreeLLMAPI\` |
| macOS | `~/Library/Application Support/FreeLLMAPI/` |
| Linux | `~/.config/FreeLLMAPI/` |

## 🚨 Limitações Importantes
- **Não para produção** - free tiers são provisórios
- **Quota diária** - modelos top têm limites pequenos
- **Reset UTC midnight** - todas as quotas reseta no meio-dia UTC
- **Latência variável** - depende do provedor disponível

---
_Note gerada automaticamente pelo [[Hermes Forge]]._