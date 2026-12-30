---
tags: [memoria, arquitetura, mercado-financeiro, opcoes-binarias, python]
data: 2026-12-28
origem: Antigravity
---
# Bússola da Intuição Financeira — Arquitetura e Decisões

Sistema quantitativo multi-fator em Python localizado em `e:\analsiegrafica\automated-analysis\` para análise de **Ações B3** e **Opções Binárias (Forex/Crypto)**.

> **Aviso:** Ferramenta de apoio à decisão e estudo quantitativo — não executa ordens reais.

## Escopo e Ativos Padrão
- **Ações B3 (`mode="stocks"`):** `PETR4.SA`, `VALE3.SA`, `BBDC4.SA` (timeframe padrão `15m`).
- **Opções Binárias (`mode="binary"`):** `EURUSD=X`, `GBPUSD=X`, `USDJPY=X`, `BTC-USD`, `ETH-USD` (timeframe padrão `5m`, expiração configurável em velas e payout de referência `0.85`).
- Normalização automática de tickers (`PETR4` → `PETR4.SA`, `EURUSD`/`EUR/USD` → `EURUSD=X`, `BTCUSD` → `BTC-USD`, `XAUUSD` → `GC=F`).

## Estrutura de Módulos
- `config.py` — Contratos (`LayerSignal`, `AnalysisResult`), constantes, pesos Bayesianos padrão, normalização/inferência de modo, formatação de preços e caminhos de saída Obsidian.
- `data_feed.py` — Ingestão via `yfinance`, achatamento de MultiIndex, cache acumulativo SQLite (`market_cache.sqlite`), respeito aos limites intradiários do Yahoo Finance (`1m` 7d, `2m/5m/15m` 60d, `1h` 730d) e proxy causal de volume para Forex (`range_proxy`).
- **6 Camadas Analíticas (estritamente causais e invariantes de escala):**
  1. `structure.py` — OCO/OCOI, triângulos, canais e zonas de suporte/resistência.
  2. `volume_leak.py` — Picos de volume/atividade sem gap e sem candle extremo (`VOLUME_INSTITUCIONAL_UP`/`DOWN`).
  3. `entropy_trap.py` — Entropia de Shannon sobre retornos discretizados + compressão + rompimento (`ZONA_DESPORTACAO_BREAK`).
  4. `genetic_memory.py` — DNA OHLCV vetorizado via NumPy batched matmul (`horizon=5` ações / `horizon=expiry_candles` OB).
  5. `pattern_break.py` — Desvio residual de ciclos/autocorrelação via `z-score` (`PATTERN_BREACH`).
  6. `classical.py` — RSI(14) + divergências, MACD(12,26,9), Bollinger(20,2) e Volume EMA(20).
- `bayesian_filter.py` — Posterior log-space com guardrail multi-fator (sinal isolado < 80%, ≥2 camadas para BUY/SELL/CALL/PUT >85%, ≥3 para STRONG >95%) e detector de contradição (`ANÁLISE_QUEBRADA`).
- `signal_generator.py` — Integração das 6 camadas + filtro Bayesiano para B3 e OB (cálculo de `binary_action`, `expiry_label` e `estimated_ev`).
- `backtester.py` — Backtest em **mão fixa (sem Martingale)** para ações e OB (`ITM`/`OTM`/`ATM`, WR líquido, Breakeven `1/(1+b)`, EV, ROI, Max Losing Streak), auto-calibração cronológica 60/40 (`calibrated_weights.json`) e exportação Markdown/CSV.
- `alert_engine.py` — Gating estrito (`STRONG_BUY`/`STRONG_CALL`, `STRONG_SELL`/`STRONG_PUT`, `ANÁLISE_QUEBRADA`), formatação diferenciada B3 vs OB, `TelegramAlertBot` (`/analisar`, `/binaria`, `/ob`, `/script`, `/status`, `/backtest`) com modo dry-run seguro, e painel Flask dark mode (`/`, `/api/health`, `/api/signals`, `/api/analyze/<ticker>`, `/api/brokers`, `/api/generate-script`, `/api/download-script`).
- `script_generator.py` — Diagnóstico causal de regime, torneio walk-forward (60/40) e compilador de scripts por corretora (`Quadcode .lua`, `Pine Script v5 .pine`, `MQL4 .mq4`, `MQL5 .mq5`).
- `worker_loop.py` / `Dockerfile` / `docker-stack.yml` / `DEPLOY-SWARM.md` — Stack Docker Swarm padrão `srv-app4` (`rede_riquet3`, `letsencryptresolver`, volume externo `bussola_data`).
- `main.py` — CLI unificada (`--mode`, `--analyze`, `--multi-tf`, `--interval`, `--expiry`, `--payout`, `--days`, `--backtest`, `--calibrate`, `--cron-run`, `--bot`, `--web --port`).

## Decisões Técnicas Chave
1. **Zero look-ahead bias:** Todas as 6 camadas e a calibração (split cronológico 60/40) usam apenas informação passada/presente (`<= t`).
2. **Proxy de volume para Forex:** Quando `Volume` falta ou tem >80% zeros, usa-se amplitude relativa normalizada por média móvel causal (`range_proxy`), evitando `NaN` e preservando `volume_leak`, `genetic_memory` e `classical`.
3. **Gestão Anti-Martingale:** Backtests de OB avaliam exclusivamente mão fixa (`+payout` no ITM, `-1.0` no OTM, `0.0` no ATM).
4. **Zero ruído nos alertas:** Telegram dispara exclusivamente em `STRONG_BUY`/`STRONG_CALL`, `STRONG_SELL`/`STRONG_PUT` ou `ANÁLISE_QUEBRADA`.
5. **Persistência dupla:** Relatórios Markdown (com frontmatter YAML) e CSV exportados tanto para `E:\CofreObsidian\Analises\MercadoFinanceiro\` quanto para `automated-analysis/reports/`.

## Links Relacionados
- Projeto local: `e:\analsiegrafica\automated-analysis\README.md`
- Relatórios no cofre: `E:\CofreObsidian\Analises\MercadoFinanceiro\`
- Índice de Memórias: [[00 - Índice Memórias]]

## Deploy Produção & Autenticação (2026-12-29)
- **Domínio:** `https://bif.riquest.com.br` (`srv-app4`, Portainer `painel3.riquest.com.br`, Traefik v3.5.3, `rede_riquet3`, `letsencryptresolver`).
- **Imagem GHCR:** `ghcr.io/alexbuzatto/bussola-financeira:latest` (`sha256:05ab59af157d88eb29861707fac523939fcf91461d653987210e94a155a8c2db`).
- **Auditoria Scripts IQ Option + 4 Estratégias Anti-Repaint + Correção Lua/Pine (2026-12-30):** Auditados 47 arquivos (16 únicos + `SCRIPT DE FLUXO`) em `C:\Users\Alex\Downloads\scripts`. Rejeitados 4 scripts que repintam (`Indicador MHI M1 V2` hindsight, `PowerBear`, `SCRIPT MACETADO 2023`, `ESTRATEGIA SR1 2022` com `offset=-1`) e 8 duplicados/ruído. Incorporadas 4 estratégias estritamente causais (`quantum_strategies.py`, `script_generator.py`, `alert_engine.py`, total = **16 estratégias**): `engulf_trap` (55.59% OOS, EV +0.0284), `elder_impulse_trap` (54.75% OOS, EV +0.0128), `magia_exhaustion` (54.49% OOS, EV +0.0080) e `fluxo_otc` (4-velas OTC, 66.7% EUR 1m, filtrada pelo torneio 60/40). Corrigidos bugs críticos do gerador Quadcode Lua (`make_series()` para sinais/histórico sem indexar booleanos, `bars_ready` + `nz()` contra `nil`, `shape_style.arrowup/arrowdown`) e Pine Script v5 (`minRngOk` declarado). Verificado: `159 passed, 0 failed` e 36/36 scripts auditados.
- **Alinhamento de Marcadores na Vela de Entrada (`::v3::`, 2026-12-30):** Corrigido desvio visual de 1 vela onde setas eram plotadas na vela de sinal (`i`) mas avaliadas em `i+1`. Agora cada sinal é plotado e travado na **vela real de entrada (`i+1`)** usando `entry_price = Open[i+1]` e `target_ts = entry_ts + (exp_candles - 1) * iv_sec` no namespace `f"{interval}::v3::{sig_ledger_key}"`, exibindo `➖` para empates (`TIE`). Verificado com `152 passed, 0 failed` e auditoria visual/API (`BTCUSD 1m`: 4/4, `EURUSD 1m`: 15/15, `0` divergências).
- **Segurança Token Telegram Placeholder (2026-12-30):** `alert_engine.py` valida tokens (`_is_valid_telegram_token` + `try/except`) para que valores placeholder (`SUBSTITUIR_PELO_TOKEN`) entrem em `dry_run=True` sem derrubar `worker_loop.py`.
- **Scripts Universais por Padrão (2026-12-30):** `script_generator.py` gera scripts `"Bussola Universal - <estratégia>"` aplicáveis a qualquer par/tempo (Lua `use_fixed_sr=false`/`show_dynamic_sr=true`, Pine v5 `useFixedSR=false`/`showDynamicSR=true`, MQL4/MQL5 `InpUseFixedSR=false` com canal dinâmico de 20 velas).
- **DagoTrading & 12 Estratégias Causais (2026-12-29):** Integradas 3 novas estratégias em `quantum_strategies.py` (`tendencia_5em1`, `crt_sweep`, `big_value_zones` → 62.5% OOS EURUSD 5m / 63.9% BTCUSD 5m), totalizando 12 estratégias, mais placar anti-repaint `WIN/LOSS/EMPATE` nos scripts Lua.
- **Card Semáforo + Relógio de Vela + Modo Auto Visível (2026-12-29/30):** `#eg-hero` (3 estados claros: `NÃO ENTRAR AGORA`, `PREPARE`, `ENTRAR AGORA`), `#eg-candle-clock` permanente (`Fecha em MM:SS`), `fetch_live_chart_data(..., limit_bars=450)` + `fetchJsonSafe` em `/api/analyze/<ticker>`, e exibição da estratégia vencedora no modo `Auto` (`#c-active-strat-badge` / `openScriptFromChart()` passando `resolved_id`).
- **Feed Real Forex Spot Kraken + Reparo Causal OHLC (2026-12-29):** Yahoo Finance retornava 100% de velas achatadas (`O==H==L==C`) em `EURUSD=X`/`GBPUSD=X`/`AUDUSD=X`/`NZDUSD=X` `1m`. `data_feed.py` agora usa `api.kraken.com` (`ZEURZUSD`, `ZGBPZUSD`, `ZUSDZCAD`) com velas OHLCV e volume reais (polling 4s) e aplica `_repair_degenerate_ohlc` (estritamente causal, `Open[i]=Close[i-1]`) em qualquer fallback/par Yahoo achatado.
- **Sincronização Timeframe↔Expiração & Sinais Seletivos Anti-Chute (2026-12-29):** Corrigido `interval_to_seconds` (`config.py`) e `sync_and_get_projection` (`immutable_ledger.py`) para remover o sufixo `::...` antes de formatar a expiração (`1m` agora mostra `1m (1 vela)`, não `5m`). Dropdowns `#c-expiry`/`#s-expiry` atualizam automaticamente com o timeframe. Adicionado cooldown anti-chute (`max(5, expiry+3)` velas) + gating multi-fator sem contradição + remoção dos círculos `🎯` sobre as velas + checklist de 4 critérios ao vivo no card `🎯 Alerta & Momento de Entrada`.
- **Banco de Usuários & SuperAdmin:** `auth_db.py` (`BUSSOLA_DATA_DIR/bussola_users.sqlite`, modo WAL) + `auth_ui.py` (`/login`, `/register` com fila de aprovação ativa por padrão, `/account/password` + `POST /api/account/password` para todos os usuários alterarem a própria senha, `/admin` exclusivo SuperAdmin `alexbsbb2@gmail.com` com planos `free`/`pro`/`vip`, validade, bloqueio e modal `#pass-modal` de alteração de senha).
- **Volume compartilhado:** `bussola_data` (`/app/data`, criado automaticamente pela stack com `driver: local`).
- **Estratégias Quânticas & Alertas Permanentes (2026-12-29):** `quantum_strategies.py` adicionou `elastic_quant` (Connors RSI + ρ₁ + VR → 60.9% OOS agregado), `chameleon_hurst` (VR switcher → 59.3% OOS) e `markov_wilson` (Markov 3ª ordem + Wilson LB → 61.2% OOS BTC 1m). Corrigido o desaparecimento de sinais no gráfico (`signal_ledger_interval` estável, gravação unificada dos sinais da estratégia ativa, `get_resolved_projection_markers` e placar permanente `#c-sig-score`).
- **Projeção Seletiva/Parametrizável (2026-12-29):** `immutable_ledger.py` + `alert_engine.py` suportam modos `sniper` (padrão na UI: cooldown 5v / ≥62%), `ultra` (10v / ≥65%), `moderate` (3v / ≥58%), `continuous` e `custom` (`localStorage`), com estados `ANALYZING_COOLDOWN`, `WAITING_SETUP` e `LOCKED`.
- **Catálogo Selecionável de Pares & Status de Mercado/OTC (2026-12-29):** `config.py` adicionou `ASSET_CATALOG` (29 ativos: 8 Cripto, 12 Forex/Ouro, 9 B3), limpeza de sufixos `OTC` em `normalize_ticker`, `get_market_status` (`OPEN_24_7`, `OPEN`, `OTC`, `CLOSED`) e `get_asset_catalog_with_status`. `alert_engine.py` expôs `GET /api/assets`, anexou `market_status` em `/api/chart/<ticker>` e `/api/analyze/<ticker>`, substituiu os campos de texto livres por dropdowns agrupados com fallback `"✏️ Digitar outro ativo..."` na Consulta Rápida, Gráfico ao Vivo e Gerador de Scripts, e adicionou banner informativo quando o par está em `OTC` ou `CLOSED`.
