---
tags: [projeto, bussola, mega-sena, estatistica, simulacao]
data: 2026-11-16
origem: Hermes-Agent
---

# 🎲 Projeto: Bússola da Intuição (Mega Sena / Padrões Numéricos)

## 📌 Objetivo
Desenvolver um sistema em Python para simular a "previsão" de resultados numéricos (1 a 60) através de análise de dados históricos, padrões de frequência e simulações estatísticas (backtesting).

---

## 🧠 Lógica e Componentes
1. **Grupos Quentes:** Mapeamento de dezenas por faixas (1-10, 11-20, etc.) para identificar quais grupos saem com mais frequência ou entram em ciclos de repetição.
2. **Números Guardiões:** Identificação de dezenas que retornam rapidamente após um período de ausência (latência).
3. **Soma das Dezenas:** Monitoramento da faixa de soma ideal dos 6 números sorteados (média histórica e desvio padrão).
4. **Simulação e Backtesting:** Comparação de gerações hipotéticas com dados reais do passado para medir acertos parciais, proximidade de soma e eficácia dos blocos quentes.

---

## 🛠️ Arquitetura Proposta (Scripts)
- `data_collector.py`: Coleta ou carrega o histórico de sorteios.
- `pattern_analyzer.py`: Processa frequência, blocos quentes, latência e somas.
- `bussola_core.py`: Aplica a lógica da bússola para gerar combinações com pontuação de confiança.
- `backtester.py`: Roda simulações contra o histórico real (sem expor ao usuário, refinando os parâmetros).
- `bussola_intuicao.py` (ou Bot Telegram / Interface Web): Exibe os palpites gerados de forma prática.
