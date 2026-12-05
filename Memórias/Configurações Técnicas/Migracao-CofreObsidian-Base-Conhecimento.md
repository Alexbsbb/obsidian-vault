---
tags: [memoria, config, conhecimento-base, obsidian]
data: 2026-12-01
origem: Gerente-de-Equipe
---
# Migração: E:\CofreObsidian como Base Padrão de Conhecimento

## Decisão
A pasta `E:\CofreObsidian` é a **base de conhecimento padrão** para os agentes e LLMs do usuário. Toda a memória durável e procedimentos reutilizáveis devem ser migrados/espelhados aqui para que todos os agentes acessem e consumam os mesmos conhecimentos.

## Estrutura
- `E:\CofreObsidian\Memórias\` — memórias duráveis, chaves, configurações
- `E:\CofreObsidian\Skills\` — skills reutilizáveis (Hermes Forge, FreeLLMAPI, etc.)
- `E:\CofreObsidian\Memórias\Configurações Técnicas\` — infra, SSH, OAuth

## Regra de compartilhamento
- **Chaves de API**: nunca expor em texto completo; usar máscara (`prefixo...[redacted]`)
- **Credenciais**: nunca em tabela compartilhada
- **Acesso**: todos os agentes podem ler; só o dono (usuário) autoriza alterar

## Provedores FreeLLMAPI adicionados (01/12/2026)
Adicionados via dashboard: Requesty, Cohere, Mistral, cheapllm.shop, BazaarLink, Puter.
Contagem: **49 de 94** provedores configurados.

## Problemas conhecidos
- Erros `Unsupported state or unable to authenticate data` em AnyAPI, api.runware.ai e Custom (OpenAI-compatible) — provável problema no lado do servidor FreeLLMAPI, requer verificação/suporte.
- Bloqueados (requerem ação humana/CAPTCHA/QR): Routeway, LLM7, PowerTokens, Moondream, LongCat.

## Consumo
Ao iniciar tarefas relacionadas a LLM/FreeLLMAPI, consultar:
- `Memórias\Chaves-API-LLM.md` — chaves mascaradas
- `Skills\free-llmapi-skill.md` — configuração e uso
- `Skills\free-llmapi-providers.md` — provedores e quotas
- `Skills\free-llmapi-diagnostico.md` — diagnóstico remoto
