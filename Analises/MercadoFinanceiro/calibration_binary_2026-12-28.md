---
tags: [analise-quantitativa, backtest, mercado-financeiro, opcoes-binarias]
data: 2026-12-28
origem: Antigravity
---

# Relatório de Calibração e Backtest — Opções Binárias (Forex/Crypto)

> **Gerado em:** 2026-12-28T20:35:16.211076+00:00
> **Aviso:** Ferramenta de apoio à decisão e estudo quantitativo — não executa ordens reais.

> **Gestão:** Simulação em **mão fixa (sem Martingale)**.

## Métricas Consolidadas (Opções Binárias)

| Métrica | Valor |
| :--- | :---: |
| Total de Operações | 15 |
| ITM (Gain) | 8 |
| OTM (Loss) | 6 |
| ATM (Empate) | 1 |
| Payout Referência | 85% |
| Win Rate Líquido | **57.14%** |
| Breakeven Win Rate | 54.05% |
| EV por Trade | **+5.71%** (+0.0571 u) |
| ROI Mão Fixa | +5.33% |
| Max Losing Streak | 2 |
| Max Drawdown | 2.60% |

### Breakdown por Expiração

| Expiração | Trades | ITM | OTM | ATM | Win Rate | EV (%) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| 1v | 15 | 8 | 6 | 1 | 57.14% | +5.71% |

## Auto-Calibração Cronológica (60% Treino / 40% Teste)

| Conjunto | Trades | Win Rate | Métrica Extra |
| :--- | :---: | :---: | :---: |
| Baseline In-Sample (60%) | 341 | 42.02% | EV -22.25% |
| Baseline Out-of-Sample (40%) | 242 | 42.24% | EV -21.85% |
| Calibrado In-Sample (60%) | 27 | 62.50% | EV +15.62% |
| Calibrado Out-of-Sample (40%) | 15 | 57.14% | EV +5.71% |

## Performance por Camada Oculta

| Camada | Trades | Win Rate | Extra |
| :--- | :---: | :---: | :---: |
| Estrutura Gráfica | 15 | 57.14% | EV +5.71% (ITM 8 / OTM 6) |
| Volume Institucional | 1 | 0.00% | EV -100.00% (ITM 0 / OTM 1) |
| Genética | 4 | 75.00% | EV +38.75% (ITM 3 / OTM 1) |
| Quebra de Padrão | 15 | 57.14% | EV +5.71% (ITM 8 / OTM 6) |
| Clássicos | 1 | 0.00% | EV -100.00% (ITM 0 / OTM 1) |
