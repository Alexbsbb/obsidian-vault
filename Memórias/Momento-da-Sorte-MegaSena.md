---
tags:
  - projeto
  - megasena
  - momentodasorte
  - saas
  - flask
  - docker
data: 2026-12-18
origem: Antigravity
---

# Momento da Sorte — Bússola da Intuição (Simulador Estatístico Mega-Sena)

- **Workspace:** `e:\MEGASENA`
- **Domínio:** `momentodasorte.riquest.com.br` (`srv-app3`, rede `rede_riquet3`, Traefik + Portainer Swarm)
- **Stack:** Flask 3, SQLAlchemy, Gunicorn, PostgreSQL 16 (`portainer-stack.yml`), Stripe (opcional), SMTP para reset de senha.

## Módulos
- `data_collector.py`: coleta/carrega `data/megasena.csv` (3.099 concursos oficiais carregados até 2026-12-18).
- `pattern_analyzer.py`: estado incremental (`PatternState`) com frequência total/recente, latência (guardiões), soma e paridade.
- `bussola_core.py`: motor de score e Índice de Aderência aos Padrões (rotulado como simulador estatístico, sem promessa de acerto).
- `backtester.py`: validação walk-forward comparada a palpites aleatórios; último relatório em `E:\CofreObsidian\Analises\MegaSena\backtest_20261218_1536.md`.
- `app.py`, `models.py`, `extras.py`: SaaS multiusuário com landing page dinâmica, cadastro/login, troca de plano, gestão admin (`/admin`, `/admin/users`), limite diário por plano, rate limit de login, reset de senha e integração Stripe.

## Publicação Docker (GHCR)
- **Imagem:** `ghcr.io/alexbuzatto/momentodasorte:latest` (`linux/amd64`, digest `sha256:f55fe6e5febf23f1de12d6bde2f334e6bbb2a0f03824a5023bda70f83b9ec305`).
- **Pitfall Docker Desktop 29.x + GHCR:** usar sempre `docker push --platform linux/amd64 ghcr.io/alexbuzatto/momentodasorte:latest`.
- **Repositório GitHub (privado):** `https://github.com/alexbuzatto/momentodasorte` (branch `main`, commit `3bb59e5`). O token do `gh`/Argus (fine-grained) não enxerga este repo; o push foi feito com um PAT clássico passado por header (não gravado no remote).
