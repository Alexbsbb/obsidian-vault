---
tags:
  - projeto
  - megasena
  - momentodasorte
  - saas
  - flask
  - docker
data: 2026-12-21
origem: Antigravity
---

# Momento da Sorte — Bússola da Intuição (Simulador Estatístico Mega-Sena)

- **Workspace:** `e:\MEGASENA`
- **Domínio:** `momentodasorte.riquest.com.br` (`srv-app3`, rede `rede_riquet3`, Traefik + Portainer Swarm)
- **Stack:** Flask 3, SQLAlchemy, Gunicorn, PostgreSQL 16 (`portainer-stack.yml`), Stripe (opcional), SMTP para reset de senha.

## Módulos e Unificação (2026-12-21)
- `data_collector.py`: coleta/carrega `data/megasena.csv` (histórico oficial de concursos).
- `pattern_analyzer.py`: estado incremental (`PatternState`) com frequência total/recente, latência (guardiões), soma e paridade.
- `bussola_core.py`: motor de score e Índice de Aderência aos Padrões (rotulado como simulador estatístico, sem promessa de acerto).
- **Motores avançados unificados:** `entropy_analyzer.py` (análise de entropia), `genetic_pattern.py` (otimização genética de padrões) e `pairing_analyzer.py` (análise de pares/duplas com cache em `data/pairing_analysis_cache.json`).
- `backtester.py`: validação walk-forward comparada a palpites aleatórios; relatório anterior em `E:\CofreObsidian\Analises\MegaSena\backtest_20261218_1536.md`.
- **Camada Web/SaaS modular:** `app.py`, `models.py`, `extras.py`, `auth_utils.py`, `routes_analytics.py`, `routes_saas.py`, templates atualizados e assets em `static/app.js` e `static/style.css` — UI profissional unificada, planos diferenciados com limites e recursos por tier, landing page dinâmica, cadastro/login, troca de plano, gestão admin (`/admin`, `/admin/users`), rate limit de login, reset de senha e integração Stripe.
- **Laboratório de Estratégias (`strategy_engine.py`, commit `1ab6173`):**
  - **Fechamentos Matemáticos (Wheeling)** (`/api/fechamento`) com cobertura gulosa de subconjuntos (`quadra_se_4`, `quadra_se_5`, `quina_se_5`), seleção automática de dezenas via Bússola e exportação CSV/JSON.
  - **Diversificação de Lote** (`diversificar=True` em `/api/gerar` e `/api/completar`) maximizando cobertura única (`cobertura_lote`).
  - **Índice de Originalidade Anti-Rateio** (`calcular_originalidade`, 0–100) + **Mini-Volante 6×10** em todas as combinações.
  - **Conferidor Histórico** (`/api/conferir`) vetorizado contra toda a base histórica (1 jogo no Grátis, lote ilimitado no Pro).
  - **Simulador de Orçamento & Bolão** (`/api/bolao`) comparando Apostas Simples, Aposta Múltipla e Fechamento Reduzido com cálculo por cota e probabilidades exatas.
  - **Auditoria Científica Qui-Quadrado (χ²)** (`/api/auditoria`) com testes de uniformidade de dezenas/blocos, repetição consecutiva e autocorrelação da soma (Wilson-Hilferty sem SciPy).
  - **Entitlements & Super Admin:** 3 novas colunas migradas automaticamente (`allow_wheeling`, `allow_originality`, `allow_bolao`, ativadas em planos pagos existentes e `False` no Grátis) e acesso irrestrito sem cobrança/Stripe para Super Admin.

## Publicação Docker (GHCR)
- **Imagem:** `ghcr.io/alexbuzatto/momentodasorte:latest` (`linux/amd64`, digest `sha256:65703c48eb6109d3fbbfd192adf8d31dc200fd3d141ecf133a0af391d73f5edb`).
- **Smoke test container (2026-12-21):** `/health` -> `200` (`ok`), `/` -> `200` contendo `"Momento da Sorte"`.
- **Pitfall Docker Desktop 29.x + GHCR:** usar sempre `docker push --platform linux/amd64 ghcr.io/alexbuzatto/momentodasorte:latest`.
- **Repositório GitHub (privado):** `https://github.com/alexbuzatto/momentodasorte` (branch `main`, commit local `1ab6173`). O `git push origin main` com as credenciais locais retorna `Repository not found` porque o token local (`gh`/Argus fine-grained) não enxerga este repo privado; push requer PAT com acesso ao repositório.
