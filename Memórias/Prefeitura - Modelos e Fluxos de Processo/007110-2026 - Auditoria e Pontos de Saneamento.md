---
tags: [prefeitura, auditoria, processo-7110-2026, saneamento, procuradoria, lei-14133]
data: 2026-11-30
processo: "007110/2026"
orgao: "Secretaria Municipal de Tecnologia e Inovação - SEMTI"
mapa_riscos: "[[007110-2026 - Mapa de Riscos]]"
origem: Antigravity
---

# 🔍 Auditoria Técnica Pré-Procuradoria — Processo nº 007110/2026

Análise minuciosa das **74 páginas** dos autos do Processo Administrativo nº **007110/2026** (DFD nº 000220/2026, ETP nº 000251/2026, Checklist nº 000029/2026, Cotação nº 000163/2026, Quadro Comparativo nº 000097/2026, Preço Médio nº 000099/2026 e Certidão nº 000043/2026).

Foram identificados **8 achados críticos** que precisam ser saneados pela **SEMTI** em conjunto com a **SEMSUGEC** antes da finalização do Termo de Referência (TR) e remessa à Procuradoria Jurídica, evitando reprovação jurídica ou questionamentos do Controle Interno e TCE/ES.

---

## 🚨 Os 8 Achados Críticos nos Autos

### 1. Omissão do Lote 2 (Link de Backup) no Relatório de Preços Médios e na Certidão Final
* **Onde ocorre:** Págs. 64, 66, 67–71 e 73.
* **O que foi encontrado:** Na proposta da Localnet Telecom Ltda. (pág. 34), o Lote 2 (Link de Backup) ficou em branco (`Inabilitado` na pág. 64). Ao gerar o **Relatório de Preços Médios de Compras nº 000099/2026** (págs. 67–71), o sistema pulou do Item 1 (Lote 1) direto para o Item 3 (Lote 3), **excluindo o Lote 2 do cálculo global**. Consequentemente, o valor certificado de **R$ 1.282.100,00** (pág. 73) repete exatamente o total isolado da Localnet (pág. 66), deixando o Lote 2 sem preço estimado oficial.
* **Saneamento obrigatório:** Diligenciar à SEMSUGEC para reincluir o Lote 2 no Relatório de Preços Médios com cotações válidas e emitir nova Certidão de Pesquisa de Preços.

### 2. Discrepância de 2.632% no Banco de Preços entre Lote 1 e Lote 2
* **Onde ocorre:** Págs. 39, 44–47 e 64.
* **O que foi encontrado:** Embora o ETP (pág. 19) registre que o Lote 2 tem especificação idêntica ao Lote 1 (`2 Gbps simétrico, dedicado, SLA 99,5%`), a cotação do Banco de Preços fechou o Lote 1 em **R$ 19.033,33/mês** (incluindo link de 200 Mbps de Araçariguama/SP) e o Lote 2 em **R$ 696,63/mês** (misturando contratação de 200 Mbps da Câmara de Tapera/RS e item unitário de Primavera do Leste/MT em unidade L/MES), gerando uma diferença de 2.632% para o mesmo objeto.
* **Saneamento obrigatório:** Padronizar a cesta de preços dos Lotes 1 e 2 no Banco de Preços utilizando exclusivamente parâmetros equivalentes a **2 Gbps simétrico dedicado**, descartando links de 200 Mbps ou unidades incompatíveis.

### 3. Cotações Incompatíveis no Banco de Preços do Lote 5 (Equipamentos Hospitalares e Rolos de Cabo)
* **Onde ocorre:** Págs. 54–58.
* **O que foi encontrado:** Nos Itens 7, 8 e 9 do Lote 5 (serviço contínuo de interligação por fibra óptica 300 Mbps full duplex), foram utilizadas atas do Banco de Preços referentes a:
  * *Fornecimento de sistema de endoscopia / Cabo Fibra Ótica* (USP – PROGMED Rio Equipamentos Hospitalares, R$ 2.000,00);
  * *Aquisição de materiais permanentes hospitalares* (Hospital Militar de Área de São Paulo – HOLPEMED Materiais Médicos, R$ 1.998,94);
  * *Aquisição de rolo de cabo fibra óptica 1000m* (UFV e Base Aérea de Campo Grande).
* **Saneamento obrigatório:** Expurgar as atas de materiais hospitalares e rolos de cabo avulso, substituindo-as por contratações similares de **serviço de comunicação de dados / link ou circuito de fibra óptica**.

### 4. Erro de Multiplicação Anual (12 Meses) nos Lotes 3 e 4 (Subestimativa de ~R$ 430 mil)
* **Onde ocorre:** Pág. 18 (ETP) vs. Págs. 34–35, 64 e 67 (Cotação).
* **O que foi encontrado:** O ETP (pág. 18) calcula corretamente o custo anual multiplicando pelos 12 meses de vigência:
  * Lote 3 (20 veículos): `20 × R$ 1.200,00 × 12 meses = R$ 288.000,00`;
  * Lote 4 (20 pontos fixos): `20 × R$ 800,00 × 12 meses = R$ 192.000,00`.
  Contudo, na Pesquisa de Preços nº 000170/2026 (págs. 34–35, 64 e 67), a quantidade lançada foi apenas `20` (totalizando **R$ 24.800,00** por lote na Localnet e R$ 27,7 mil / R$ 29,0 mil no Banco de Preços), omitindo o fator de 12 meses (`240 Ponto/Mês`). Isso gera uma subestimativa de aproximadamente **R$ 430.000,00** e distorce artificialmente o enquadramento dos lotes abaixo de R$ 80.000,00 para exclusividade ME/EPP (LC 123/2006).
* **Saneamento obrigatório:** Corrigir a quantidade anual para `240 Ponto/Mês` (20 pontos × 12 meses) em cada um dos Lotes 3 e 4 (e verificar o mesmo critério para os 50 pontos × 12 meses no Lote 6) no sistema E&L antes do TR.

### 5. Contradição Contrato Contínuo × SRP e Alerta de Direcionamento no Checklist SEMSUGEC
* **Onde ocorre:** Pág. 16 e 25 (ETP) vs. Pág. 27 (Checklist nº 000029/2026).
* **O que foi encontrado:**
  1. O ETP afirma expressamente na pág. 16 que se trata de *"contrato de prestação de serviço contínuo, com vigência de 12 (doze) meses, os quantitativos são fixos (...), não se aplicando registro de quantitativo máximo"*. Já o Checklist da SEMSUGEC (pág. 27) marca `O objeto trata-se de Sistema de Registro de Preços? (x) Sim` e `IRP: (x) Não se aplica`.
  2. Mais grave: na mesma pág. 27, o Checklist assinalou **`(x) Sim`** para a pergunta **`"O objeto está excessivamente detalhado a ponto de configurar possível direcionamento?"`**. Manter essa marcação nos autos sem retificação ou justificativa técnica formal inviabiliza o parecer jurídico favorável (art. 9º, I e art. 41, I da Lei nº 14.133/2021).
* **Saneamento obrigatório:** Emitir despacho/nota técnica conjunta entre SEMTI e SEMSUGEC retificando ou justificando o Checklist nº 000029/2026 e uniformizando a escolha jurídica entre **Contrato de Serviços Contínuos** (recomendado pelo ETP) ou **SRP** (caso em que exigirá justificativa e Certidão de Dispensa de IRP conforme art. 86, §1º da Lei 14.133/21).

### 6. Contradição Interna no Lote 5 e Placeholder Inacabado no Lote 6
* **Onde ocorre:** Págs. 17 e 18 (ETP).
* **O que foi encontrado:**
  * No quadro da pág. 17, os itens 05 a 10 do Lote 5 determinam *"pagamento efetuado sob a forma de mensalidade por ponto"*, mas na memória de cálculo da pág. 18 afirma-se *"Serviço de execução única, sem recorrência mensal"* (`600 × R$ 1.000,00 = R$ 600.000,00`).
  * No Lote 6 (pág. 18), constam literalmente os marcadores inacabados **`"[X] unidades × R$ 1.200,00/mês × 12 meses = R$ [CALCULAR E PREENCHER]. Referência: 10 pontos..."`** — enquanto na pág. 17 constam `50 Ponto/Mês`.
* **Saneamento obrigatório:** Harmonizar a redação definitiva no Termo de Referência (definindo claramente se o Lote 5 é mensalidade por circuito ativo ou taxa única de implantação/instalação, e fechando o cálculo definitivo de pontos × meses do Lote 6).

### 7. Erro de Copiar/Colar na Certidão Final nº 000043/2026
* **Onde ocorre:** Pág. 74.
* **O que foi encontrado:** Observação destacada em amarelo certificando que *"a unidade de medida 'par', prevista no Estudo Técnico Preliminar (ETP), não se encontra disponível para cadastramento no novo sistema, constando apenas as opções 'kit' ou 'jogo'"*. O objeto do processo 007110/2026 é integralmente telecomunicações/conectividade (unidades `Mês`, `Ponto/Mês` e `serviço`), não existindo unidade `"par"` no ETP.
* **Saneamento obrigatório:** Solicitar à Orçamentista/SEMSUGEC a supressão dessa observação alheia ao objeto ao reemitir a Certidão de Pesquisa de Preços retificada.

### 8. Deslocamento de Preços Unitários entre Faixas de Distância no Lote 5 (Quadro Comparativo nº 000097/2026)
* **Onde ocorre:** Págs. 64–65 (Quadro Comparativo) vs. Págs. 41–43 (Relatório Banco de Preços).
* **O que foi encontrado:** Ao transpor os valores unitários do Banco de Preços para o Quadro Comparativo nº 000097/2026, ocorreu deslocamento das faixas de distância nos Itens 5 a 10 do Lote 5:
  * **Item 5 (0 a 1.000 m no Quadro, pág. 64):** recebeu o valor de **R$ 2.551,33**, que no Banco de Preços (pág. 41) corresponde à faixa **acima de 10.000 metros**;
  * **Item 6 (1.001 a 3.000 m no Quadro, pág. 65):** recebeu **R$ 1.062,95**, que no Banco de Preços (pág. 41) pertence à faixa **0 a 1.000 metros**;
  * **Itens 7, 8, 9 e 10 (págs. 65):** cada um recebeu o valor unitário da faixa seguinte/deslocada (págs. 42–43), invertendo a lógica crescente de preços por quilometragem da fibra óptica.
* **Saneamento obrigatório:** Realinhar integralmente os valores unitários de referência de cada faixa de distância (0–1 km, 1–3 km, 3–5 km, 5–7 km, 7–10 km e >10 km) no sistema E&L antes da consolidação final do Quadro Comparativo.
