---
type: skill
version: 1.0.0
creator: Hermes Forge
tags:
  - skills/troubleshooting
  - hermes-forge
---

# 🛠️ Skill: [[FreeLLMAPI - Diagnóstico Remoto]]

> **Descrição:** Como verificar o que deixou de funcionar ou pode ser adicionado ao seu FreeLLMAPI em `https://freellmapi.riquest.com.br/`

## ⚡ Gatilhos de Ativação
- Verificar endpoint público: `https://freellmapi.riquest.com.br/`
- Verificar modelos: `https://freellmapi.riquest.com.br/v1/models?execution_status=ready`

## 🧠 Base de Conhecimento
- **Conceito Chave:** Seu FreeLLMAPI está em produção com domínio customizado; usa login/dashboard para gerenciamento
- **Restrições:** Endpoints protegidos por autenticação - precisa do dashboard para ver detalhes

## 📋 Passos de Execução

### 1. Acessar o Dashboard
Abra navegador e acesse: `https://freellmapi.riquest.com.br/`
- Login: use a conta que criou
- Dashboard: **Keys**, **Models**, **Fallback Chain**, **Analytics**

### 2. Verificar Modelos Prontos (via dashboard)
Navegue para **Models** page - lá você verá:
- ✅ Modelos com chave ativa
- ⚠️ Modelos com problemas  
- ❌ Modelos sem chave

### 3. Adicionar Novos Provedores (passo a passo)

#### Via Dashboard:
1. **Keys** → **Add Key**
2. Selecione o provedor (Groq, Google, HuggingFace, etc.)
3. Cole a chave API gratuita
4. Clique em **Save**

#### Provedores Recomendados para Testar:
```bash
# 1. Groq (rápido e confiável)
# Cadastre em: https://console.groq.com/
# Chave começa com: gsk_...

# 2. Google Gemini (generoso)
# Cadastre em: https://makersuite.google.com/app/apikey
# Chave começa com: AIza...

# 3. HuggingFace (variedade)
# Cadastre em: https://huggingface.co/settings/tokens
# Chave começa com: hf_...

# 4. OpenRouter (modelos free)
# Cadastre em: https://openrouter.ai/keys
# Chave começa com: sk-or-...
```

### 4. Verificar Quotas e Limites
No dashboard → **Analytics**:
- Monitore consumo por provedor
- Identifique gargalos
- Ajuste fallback chain

### 5. Testar Conexão
```bash
# Teste rápido com curl
curl -X POST https://freellmapi.riquest.com.br/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer freellmapi-" \
  -d '{
    "model": "auto:fast",
    "messages": [{"role": "user", "content": "teste"}]
  }'
```

## 💬 Exemplos Práticos

* **Problema:** Só alguns modelos funcionam
* **Diagnóstico:** Dashboard mostra "needsKey" ou "exhausted"
* **Solução:** Adicionar nova chave de provedor diferente

* **Problema:** Respostas lentas
* **Diagnóstico:** Analytics mostra alta latência em horários específicos
* **Solução:** Reordenar fallback chain, priorizar Groq para rápido

* **Problema:** Quotas esgotadas
* **Diagnóstico:** Dashboard mostra "exhausted" em modelos top
* **Solução:** Adicionar mais chaves, usar modelos secundários

---
_Veja também: [[FreeLLMAPI]] para configuração local e [[FreeLLMAPI - Providers]] para lista completa_