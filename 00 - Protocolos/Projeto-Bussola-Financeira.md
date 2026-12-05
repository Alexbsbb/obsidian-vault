---
tags: [projeto, trading, analise-tecnica, quantitativo, overclock]
data: 2026-11-16
origem: Hermes-Agent
---

# 📈 Projeto: Bússola da Intuição Financeira (Análise Gráfica & Mercado)

## 📌 Objetivo
Criar um sistema quantitativo avançado em Python para análise de ativos da bolsa (ex: PETR4.SA) em múltiplos tempos gráficos (5m, 15m, 1h, 1d), buscando sinais de alta probabilidade através de confluência de indicadores e técnicas proprietárias de "lógica oculta".

---

## 🧠 Técnicas e Lógicas Avançadas
1. **Padrões Clássicos & Indicadores de Confluência:** RSI, MACD, Bandas de Bollinger, Volume EMA e detecção de topos/fundos.
2. **Vazamento de Volume Institucional:** Identificação de picos de volume anômalos não correlacionados a notícias, indicando acumulação/distribuição "oculta".
3. **Zona de Descontração / Entropia de Mercado:** Detecção de momentos em que a volatilidade está alta mas o movimento direcional é baixo, precedendo rupturas (Quantum Breach).
4. **DNA da Vela (Memória Genética):** Comparação estatística de sequências recentes de candles com padrões históricos para estimar a direção provável.
5. **Modelo Bayesiano de Probabilidade:** Ponderação dos sinais gerados para calcular um score de confiança final (buscando confluências > 85-90%).
6. **Alertas Automáticos:** Envio de sinais críticos diretamente via Telegram ou logs em background.

---

## 🛠️ Arquitetura Proposta (Scripts)
- `data_feed.py`: Coleta dados OHLCV via `yfinance`.
- `advanced_analyzer.py`: Processa indicadores, entropia, volume institucional e DNA genético.
- `signal_generator.py`: Aplica o modelo Bayesiano e gera o veredicto (`STRONG_BUY`, `STRONG_SELL`, `HOLD` ou `ANÁLISE_QUEBRADA`).
- `backtester.py`: Valida a estratégia no histórico avaliando taxa de acerto e profit factor.
- `interface.py` / Bot Telegram: Envia alertas em tempo real.
