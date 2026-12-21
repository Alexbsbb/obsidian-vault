# Backtest Walk-Forward — Momento da Sorte

Gerado em **2026-12-21T12:59:43** · 40 concursos (2026-09-20 → 2026-12-15) · 0.11s

> **Indistinguível do aleatório** — Média de 0.725 acertos contra 0,600 do azar puro (z=-0.50, p=0.6148). Não há evidência de que os padrões aumentem a chance de acerto — exatamente o que a teoria prevê para sorteios independentes. O valor do Momento da Sorte está na organização e leitura estatística dos dados, não em prever resultados.

## Comparação de métodos

| Método | Média de acertos |
|---|---:|
| **Momento da Sorte** | **0.7250** |
| Aleatório uniforme | 0.8250 |
| 6 mais quentes | 0.5750 |
| 6 mais frios | 0.5500 |
| Esperado teórico | 0.6000 |

Teste pareado contra o aleatório: **z = -0.503**, **p = 0.6148**.

## Distribuição de acertos

| Acertos | Momento da Sorte | Aleatório | Teórico (azar) |
|:---:|---:|---:|---:|
| 0 | 42.50% | 40.00% | 51.59% |
| 1 | 42.50% | 40.00% | 37.90% |
| 2 | 15.00% | 17.50% | 9.47% |
| 3 | 0.00% | 2.50% | 0.99% |
| 4 | 0.00% | 0.00% | 0.04% |
| 5 | 0.00% | 0.00% | 0.00% |
| 6 | 0.00% | 0.00% | 0.00% |

## Outras métricas

- Taxa com **2+ acertos**: 15.00%
- Taxa com **3+ acertos**: 0.00%
- Taxa com **4+ acertos**: 0.00%
- Taxa com **5+ acertos**: 0.00%
- Erro absoluto médio da soma: **35.23**
- Acerto exato da paridade: **30.00%**
- Grupos distintos por jogo (média): **4.22**

## Melhores e piores concursos

| Concurso | Simulação | Real | Acertos |
|---:|---|---|---:|
| 3064 | `11 14 21 25 30 48` | `04 10 20 25 27 48` | 2 |
| 3087 | `10 23 27 28 40 43` | `06 10 23 25 48 50` | 2 |
| 3090 | `10 14 30 35 39 43` | `10 14 27 28 47 57` | 2 |
| 3091 | `10 23 27 28 43 54` | `04 19 22 23 28 37` | 2 |
| 3092 | `10 23 27 30 39 57` | `03 29 30 39 44 51` | 2 |

| 3060 | `17 21 27 30 43 58` | `06 15 23 36 37 38` | 0 |
| 3061 | `06 11 21 43 48 58` | `24 25 28 37 47 55` | 0 |
| 3067 | `14 27 30 35 43 48` | `01 04 17 33 41 52` | 0 |

## Leitura honesta

- Um jogo de 6 dezenas tem **1 em 50.063.860** de chance real de acertar a Sena (Quina 1/154.518 · Quadra 1/2.332 · Terno 1/81).
- A média de acertos de qualquer jogo é **0,600**; a distribuição segue a hipergeométrica (mostrada na tabela).
- Quando o simulador empata com o aleatório, isso **confirma** a teoria: os sorteios são independentes e nenhum padrão passado altera a probabilidade futura.
- O sistema serve para **estudar e visualizar** padrões estatísticos, não para garantir ganhos.

---

*Backtest walk-forward, sem vazamento de dados. Parâmetros: 60 candidatos por concurso, seed 42.*