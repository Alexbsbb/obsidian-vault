# Backtest Walk-Forward — Momento da Sorte

Gerado em **2026-12-21T13:02:03** · 80 concursos (2026-06-18 → 2026-12-15) · 0.3s

> **Indistinguível do aleatório** — Média de 0.650 acertos contra 0,600 do azar puro (z=+0.85, p=0.3933). Não há evidência de que os padrões aumentem a chance de acerto — exatamente o que a teoria prevê para sorteios independentes. O valor do Momento da Sorte está na organização e leitura estatística dos dados, não em prever resultados.

## Comparação de métodos

| Método | Média de acertos |
|---|---:|
| **Momento da Sorte** | **0.6500** |
| Aleatório uniforme | 0.5625 |
| 6 mais quentes | 0.6500 |
| 6 mais frios | 0.5875 |
| Esperado teórico | 0.6000 |

Teste pareado contra o aleatório: **z = +0.854**, **p = 0.3933**.

## Distribuição de acertos

| Acertos | Momento da Sorte | Aleatório | Teórico (azar) |
|:---:|---:|---:|---:|
| 0 | 45.00% | 55.00% | 51.59% |
| 1 | 45.00% | 35.00% | 37.90% |
| 2 | 10.00% | 8.75% | 9.47% |
| 3 | 0.00% | 1.25% | 0.99% |
| 4 | 0.00% | 0.00% | 0.04% |
| 5 | 0.00% | 0.00% | 0.00% |
| 6 | 0.00% | 0.00% | 0.00% |

## Outras métricas

- Taxa com **2+ acertos**: 10.00%
- Taxa com **3+ acertos**: 0.00%
- Taxa com **4+ acertos**: 0.00%
- Taxa com **5+ acertos**: 0.00%
- Erro absoluto médio da soma: **34.84**
- Acerto exato da paridade: **16.25%**
- Grupos distintos por jogo (média): **4.20**

## Melhores e piores concursos

| Concurso | Simulação | Real | Acertos |
|---:|---|---|---:|
| 3030 | `06 22 23 27 42 58` | `06 11 25 45 48 58` | 2 |
| 3032 | `06 17 27 30 42 58` | `08 12 23 27 42 43` | 2 |
| 3033 | `06 21 27 32 49 58` | `18 21 23 43 55 58` | 2 |
| 3072 | `06 16 17 24 43 52` | `02 06 09 16 31 40` | 2 |
| 3079 | `02 05 16 30 43 58` | `05 09 16 40 41 59` | 2 |

| 3023 | `06 17 27 28 42 58` | `22 25 30 31 39 60` | 0 |
| 3024 | `06 21 22 27 32 58` | `13 39 42 44 47 49` | 0 |
| 3025 | `06 26 27 32 40 49` | `07 14 16 21 33 58` | 0 |

## Leitura honesta

- Um jogo de 6 dezenas tem **1 em 50.063.860** de chance real de acertar a Sena (Quina 1/154.518 · Quadra 1/2.332 · Terno 1/81).
- A média de acertos de qualquer jogo é **0,600**; a distribuição segue a hipergeométrica (mostrada na tabela).
- Quando o simulador empata com o aleatório, isso **confirma** a teoria: os sorteios são independentes e nenhum padrão passado altera a probabilidade futura.
- O sistema serve para **estudar e visualizar** padrões estatísticos, não para garantir ganhos.

---

*Backtest walk-forward, sem vazamento de dados. Parâmetros: 120 candidatos por concurso, seed 42.*