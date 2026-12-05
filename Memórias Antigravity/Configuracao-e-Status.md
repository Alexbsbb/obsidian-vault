---
tags: [antigravity, config, memoria]
data: 2026-11-30
status: ativo
origem: Antigravity
---

# ⚙️ Configuração e Estado da Memória Antigravity

Esta nota documenta a integração concluída que define o cofre Obsidian como o local oficial e permanente de memórias e configurações do Antigravity.

## 📌 Configurações Ativas

- **Caminho Raiz do Cofre:** `E:\CofreObsidian`
- **Diretório de Memórias Antigravity:** `E:\CofreObsidian\Memórias Antigravity\`
- **Vault ECC Memory (MCP):** `E:\CofreObsidian\Memórias Antigravity\ecc-vault\`
  - `user`: `E:\CofreObsidian\Memórias Antigravity\ecc-vault\user`
  - `project`: `E:\CofreObsidian\Memórias Antigravity\ecc-vault\project`
  - `team`: `E:\CofreObsidian\Memórias Antigravity\ecc-vault\team`
- **Diretório de Skills:** `E:\CofreObsidian\Skills Antigravity\`
- **Protocolos e Handoffs:** `E:\CofreObsidian\00 - Protocolos\`

## 🔄 Arquivos do Sistema Integrados

1. **Instruções Globais:** `C:\Users\Alex\.gemini\GEMINI.md` aponta para `E:\CofreObsidian` como a fonte central de contexto.
2. **Regras Autônomas:** `C:\Users\Alex\.gemini\config\rules\obsidian-vault.md` configurada.
3. **Servidor MCP ECC-Memory:** `C:\Users\Alex\.gemini\config\plugins\ecc\mcp_config.json` e script de vault configurados com fallbacks diretos para o cofre.
4. **Migração:** O diretório temporário `C:\Users\Alex\.ecc` foi migrado para `E:\CofreObsidian\Memórias Antigravity\ecc-vault\` e limpo.
