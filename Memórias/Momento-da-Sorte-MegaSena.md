---
tags:
  - projeto
  - megasena
  - momentodasorte
  - saas
  - flask
  - docker
data: 2026-12-22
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
- **Multi-Modalidades da Caixa & Guia Interativo de Perfis (`lotteries.py`, `multi_engine.py`, commit `ac5a79c`):**
  - **5 Modalidades oficiais da Caixa** com seletor dinâmico de cor/tema, Mini-Volante adaptativo (`6×10`, `5×5`, `8×10`, `10×10`, `5×10`), regras oficiais, probabilidades hipergeométricas exatas e bases CSV reais (150 concursos oficiais recentes em `data/lotofacil.csv`, `data/quina.csv`, `data/lotomania.csv`, `data/duplasena.csv`, além de `data/megasena.csv`):
    - **Mega-Sena** (`#2ee6a8`, 01–60, 6–20 dez., R$ 5,00) — mantém `Bussola` + `strategy_engine` completos.
    - **Lotofácil** (`#c084fc`, 01–25, 15–20 dez., R$ 3,00) — estratégias **Moldura × Miolo** (`moldura_miolo`) e **Repetição do Concurso Anterior** (`repeticao_anterior`).
    - **Quina** (`#60a5fa`, 01–80, 5–15 dez., R$ 2,50) — estratégia **4 Quadrantes** (`quadrantes`) + terminações (0–9).
    - **Lotomania** (`#fb923c`, 00–99, 50 dez. fixas, R$ 3,00) — estratégia **4 Quadrantes**, **Jogo Espelho** (`espelho` / `incluir_espelho=True`, 50 complementares disjuntas cobrindo 00–99) e conferidor incluindo faixa de **0 acertos**.
    - **Dupla Sena** (`#f43f5e`, 01–50, 6–15 dez., R$ 2,50) — 2 sorteios por concurso com odds 1-sorteio e 2-sorteios combinadas.
  - **Guia Interativo de Perfis (`PERFIS_GUIA`, `GET /api/modalidades`, `#modal-perfis`, `#perfil-callout`):** 9 perfis com nomes acentuados em PT-BR, barras visuais de pesos, explicação "O que faz / Quando usar / Dica" e seleção em 1 clique no modal glassmorphic.
  - **Laboratório Multi-Modalidades:** `/api/resumo`, `/api/gerar`, `/api/completar`, `/api/conferir`, `/api/fechamento`, `/api/bolao`, `/api/auditoria` e `/api/atualizar` aceitam `modalidade` (padrão `megasena`, 100% retrocompatível) com gates server-side por plano.
- **Destaque Automático de Jogos Premiados no Histórico (`routes_analytics.py`, `static/app.js`, `static/style.css`, commit `c82d747`):**
  - Conferência vetorizada automática contra todo o histórico disponível (independente do recorte de `periodo`) em `POST /api/gerar`, `POST /api/palpite` e `POST /api/completar` nas 5 modalidades e todos os planos.
  - Cada combinação recebe `historico_premiacao` (`premiado`, `premio_maximo`, `total_premios`, `melhor_acerto`, `resumo`, `faixas`, `concursos`, `total_concursos`) e o payload traz `resumo_premiacoes` (`total_jogos`, `jogos_premiados`, `total_ocorrencias`, `algum_premio_maximo`, `total_concursos`).
  - Promoção estável dos jogos premiados para o topo de `combinacoes` (sincronizando `sugestao` e campos legados) e destaque visual dourado na UI (`.hist-summary-banner`, `.combo.premiado-hist`, `.alt.premiado-hist`, chips de concursos e alerta de prêmio máximo exato).
- **Cadastro e Edição Completa de Usuários pelo Super Admin (`routes_saas.py`, `templates/admin_users.html`, `templates/user_form.html`, commit `5a5fd90`):**
  - Novas rotas `@admin_required`: `GET/POST /admin/users/new` e `GET/POST /admin/users/<int:uid>/edit` com formulário completo (`user_form.html`), botão `+ Novo usuário` e link `Editar` em `/admin/users`.
  - Criação e edição de nome, e-mail, senha (obrigatória >= 8 chars na criação com gerador/mostrar-ocultar; opcional na edição mantendo a anterior se em branco), plano, status da assinatura (`active` libera plano pago sem Stripe, `none`, `past_due` retorna HTTP 402 em `/api/gerar`), privilégio Super Admin e bloqueio.
  - Guardas server-side: validação de e-mail único e comprimento mínimo de senha, bloqueio de não-admins (403) e proteção contra auto-lockout na própria conta do Super Admin (impede remoção de `is_admin` ou ativação de `blocked`).
- **Exclusão Definitiva de Planos, Toggle Ativo e 9 Perfis no Admin (`models.py`, `routes_saas.py`, `app.py`, `templates/admin_plans.html`, `templates/plan_form.html`, commit `1b959fd`):**
  - `POST /admin/plans/<int:pid>/delete` agora desvincula usuários (`plan_id = None`) e exclui o plano definitivamente do banco (com confirmação dinâmica informando quantidade de usuários desvinculados); usuários desvinculados continuam acessando `/dashboard` e `/account` sem erro 500.
  - Nova rota `POST /admin/plans/<int:pid>/toggle` (`Ativar`/`Desativar` em `/admin`) para ocultar/exibir planos sem excluí-los, e estado vazio em `/admin` quando todos os planos são removidos.
  - `seed()` em `app.py` protegido por `Plan.query.count() == 0 and User.query.count() == 0`, evitando recriação dos planos padrão após exclusão pelo Super Admin em reinicializações do container; plano `Pro` padrão e `ALL_MODES` em `models.py` expandidos para todos os 9 perfis (`equilibrado, quentes, guardioes, genetico, frios, moldura_miolo, repeticao_anterior, quadrantes, espelho`), todos selecionáveis em `plan_form.html`.
- **Bloqueio Estrito das 23 Opções de Planos, `max_numbers` Multi-Loteria, Espelho e Sanitização de API (`routes_analytics.py`, `static/app.js`, `templates/dashboard.html`, `templates/landing.html`, commit `45c957f`):**
  - **Perfis estritos (`_perfil_permitido` / `perfilPermitido`):** removido o bypass que liberava todos os perfis Pro quando qualquer modo além de `equilibrado` estava marcado e removido auto-allow incondicional de `equilibrado`; validação aplicada também em `POST /api/fechamento` e no dropdown `#wheel-perfil` (SSR + JS).
  - **`max_numbers` multi-loteria consistente (`_max_dezenas_permitido` / `maxDezenasPermitido`):** desacoplado de `allow_wheeling`; `plan_max <= 6` restringe à aposta mínima (`6/15/5/50/6`) e escala progressivamente acima de 6 (ex.: `max_numbers=8` -> Mega 8, Quina 8, Dupla 8, Lotofácil 17, Lotomania 50) com paridade 100% entre backend Python e frontend JS.
  - **Jogo Espelho estrito:** `incluir_espelho=True` (backend) e `#incluir-espelho` (SSR + JS) agora dependem estritamente do perfil `espelho` (removido acoplamento com `allow_wheeling`).
  - **Sanitização zero-vazamento e período no backtest:** `/api/resumo` remove `resumo.entropia`, `resumo.entropia_z`, `resumo.estado_entropia` quando `allow_entropy=OFF` e anula `dezenas[*].lift_genetico` (sem corromper cache) quando `allow_genetic=OFF`; `/api/completar` sanitiza `fixas_info[*].lift_genetico`; `POST /api/backtest` valida `allow_periods` antes da checagem `< 60` (retornando 403).
  - **Polimento UI:** botão `"✦ Fazer upgrade"` verifica todos os 9 módulos + contagem de perfis; `landing.html` renderiza perfis liberados em ordem determinística com nomes acentuados.
- **Anti-Rateio Ativo, Fechamento no Gerador & Pontes 1-Clique com o Laboratório (`routes_analytics.py`, `multi_engine.py`, `templates/dashboard.html`, `static/app.js`, `static/style.css`, commit `34caa19`):**
  - **Anti-Rateio ativo na geração (`priorizar_antirateio: bool`):** aceito em `/api/gerar`, `/api/palpite` e `/api/completar` nas 5 modalidades (`megasena`, `lotofacil`, `quina`, `lotomania`, `duplasena`), com gate estrito (`403`, `upgrade_required: True`, `feature: "allow_originality"`) para planos sem Anti-Rateio. Amplia o pool de candidatos, pontua originalidade e reordena por `0.65 * originalidade + 0.35 * aderência` (compatível com `diversificar=True`).
  - **Gerador Unificado (Individual × Fechamento):** barra segmentada `.gen-mode-bar` no topo do gerador alternando entre `🎯 Jogos Individuais` e `🧩 Fechamento Matemático (Wheeling)` (com lock `PRO` quando `!allow_wheeling`), além da barra `.gen-strategies` com `#priorizar-antirateio` (badge `🛡️ Anti-Rateio ativo` no resultado), `#diversificar` e `#incluir-espelho`.
  - **Pontes 1-clique Generator <-> Laboratório:** resultados armazenados em `window._ultimosJogosGerados` com barra `.result-actions` (`🔍 Ver conferência detalhada`, `🧩 Fechamento com estas dezenas`, `👥 Simular Bolão deste lote`), botão `↙ Carregar jogos recém-gerados` (`#btn-conf-carregar`) no Conferidor e guias `.lab-guide` nas 4 abas do Laboratório.

## Publicação Docker (GHCR)
- **Imagem:** `ghcr.io/alexbuzatto/momentodasorte:latest` (`linux/amd64`, digest `sha256:82f3272fcd559c3ac062798fa60349b8706c807317b58736e4cbde174592da51`).
- **Smoke test container (2026-12-22):** `mds_verify8` na porta `18008` — `/health` -> `200` (`ok`), `/` -> `200` contendo `"Momento da Sorte"` (removido após validação).
- **Pitfall Docker Desktop 29.x + GHCR:** usar sempre `docker push --platform linux/amd64 ghcr.io/alexbuzatto/momentodasorte:latest`.
- **Repositório GitHub (privado):** `https://github.com/alexbuzatto/momentodasorte` (branch `main`, commit local `34caa19`). O `git push origin main` com as credenciais locais retorna `Repository not found` porque o token local (`gh`/Argus fine-grained) não enxerga este repo privado; push requer PAT com acesso ao repositório.
