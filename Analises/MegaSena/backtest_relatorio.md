# Backtest Walk-Forward — Momento da Sorte

Gerado em **2026-12-21T13:03:09** · 30 concursos (2026-10-14 → 2026-12-15) · 0.09s

> **Indistinguível do aleatório** — Média de 0.667 acertos contra 0,600 do azar puro (z=+0.00, p=1.0000). Não há evidência de que os padrões aumentem a chance de acerto — exatamente o que a teoria prevê para sorteios independentes. O valor do Momento da Sorte está na organização e leitura estatística dos dados, não em prever resultados.

## Comparação de métodos

| Método | Média de acertos |
|---|---:|
| **Momento da Sorte** | **0.6667** |
| Aleatório uniforme | 0.6667 |
| 6 mais quentes | 0.5667 |
| 6 mais frios | 0.5333 |
| Esperado teórico | 0.6000 |

Teste pareado contra o aleatório: **z = +0.000**, **p = 1.0000**.

## Distribuição de acertos

| Acertos | Momento da Sorte | Aleatório | Teórico (azar) |
|:---:|---:|---:|---:|
| 0 | 43.33% | 40.00% | 51.59% |
| 1 | 46.67% | 53.33% | 37.90% |
| 2 | 10.00% | 6.67% | 9.47% |
| 3 | 0.00% | 0.00% | 0.99% |
| 4 | 0.00% | 0.00% | 0.04% |
| 5 | 0.00% | 0.00% | 0.00% |
| 6 | 0.00% | 0.00% | 0.00% |

## Outras métricas

- Taxa com **2+ acertos**: 10.00%
- Taxa com **3+ acertos**: 0.00%
- Taxa com **4+ acertos**: 0.00%
- Taxa com **5+ acertos**: 0.00%
- Erro absoluto médio da soma: **33.80**
- Acerto exato da paridade: **33.33%**
- Grupos distintos por jogo (média): **4.20**

## Melhores e piores concursos

| Concurso | Simulação | Real | Acertos |
|---:|---|---|---:|
| 3075 | `07 10 16 40 43 57` | `07 10 14 27 36 55` | 2 |
| 3081 | `02 04 36 40 43 57` | `10 17 42 43 57 59` | 2 |
| 3094 | `10 17 24 28 39 40` | `01 09 17 22 28 53` | 2 |
| 3070 | `01 04 36 40 43 48` | `19 27 29 43 54 60` | 1 |
| 3072 | `01 04 16 43 48 55` | `02 06 09 16 31 40` | 1 |

| 3071 | `04 05 24 43 48 53` | `12 22 41 45 51 52` | 0 |
| 3074 | `04 06 17 40 43 55` | `02 03 20 25 39 57` | 0 |
| 3076 | `07 10 16 40 43 53` | `06 30 32 38 49 57` | 0 |

## Leitura honesta

- Um jogo de 6 dezenas tem **1 em 50.063.860** de chance real de acertar a Sena (Quina 1/154.518 · Quadra 1/2.332 · Terno 1/81).
- A média de acertos de qualquer jogo é **0,600**; a distribuição segue a hipergeométrica (mostrada na tabela).
- Quando o simulador empata com o aleatório, isso **confirma** a teoria: os sorteios são independentes e nenhum padrão passado altera a probabilidade futura.
- O sistema serve para **estudar e visualizar** padrões estatísticos, não para garantir ganhos.

---

*Backtest walk-forward, sem vazamento de dados. Parâmetros: 120 candidatos por concurso, seed 42.*