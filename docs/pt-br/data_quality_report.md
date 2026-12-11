# Relatório de Qualidade dos Dados

## 1. Objetivo

Este documento registra os problemas de qualidade dos dados identificados durante as etapas de exploração e validação do Projeto de Análise de Dados de E-commerce da Olist, incluindo suas implicações analíticas, métodos de investigação, decisões de tratamento e limitações.

## 2. Tabela de Pedidos

**Fonte:** `raw.orders`

**Total de registros:** 99.441

### 2.1. Inconsistências entre Status e Datas de Entrega

Duas inconsistências foram identificadas durante a validação dos status dos pedidos e das datas de entrega aos clientes.

| Problema de qualidade dos dados | Registros afetados |
|---|---:|
| Pedidos com status de entregue sem data de entrega ao cliente | 8 |
| Pedidos cancelados com data de entrega ao cliente | 6 |
| Total | 14 |

### 2.2. Investigação dos Pedidos Cancelados

Uma investigação individual dos seis pedidos cancelados com datas de entrega registradas revelou que:

- Cinco pedidos foram entregues antes das respectivas datas estimadas de entrega.
- Um pedido foi entregue com atraso de 12 dias corridos.
- Cinco pedidos foram realizados em outubro de 2016.
- Um pedido foi realizado em fevereiro de 2018.

Os atrasos nas entregas, isoladamente, não explicam os seis cancelamentos.

Investigações complementares utilizando avaliações de clientes, registros de pagamentos, informações sobre produtos e dados dos vendedores poderão fornecer informações adicionais.

### 2.3. Decisão de Tratamento dos Dados

Todos os registros originais serão preservados no schema `raw`.

Os registros inconsistentes serão sinalizados na camada de staging e excluídos dos indicadores de desempenho de entrega quando sua inclusão comprometer a confiabilidade analítica.

Esses registros permanecerão disponíveis para análises de cancelamento e investigações complementares.

As datas de entrega ausentes não serão imputadas, e os status dos pedidos não serão modificados sem evidências que justifiquem tais alterações.

### 2.4. Validação da Métrica de Desempenho de Entrega

O cálculo inicial de atrasos nas entregas comparava timestamps completos. Entretanto, as datas estimadas de entrega eram registradas à meia-noite, o que poderia classificar incorretamente como atrasados os pedidos entregues na data prevista.

O cálculo foi revisado para comparar datas de calendário e aplicar critérios explícitos de elegibilidade.

| Métrica | Cálculo inicial | Cálculo revisado |
|---|---:|---:|
| Pedidos elegíveis | 96.476 | 96.470 |
| Entregas com atraso | 7.827 | 6.534 |
| Taxa de atraso nas entregas | 8,11% | 6,77% |

O cálculo revisado representa uma redução de 1,34 ponto percentual na taxa de atraso reportada.

Como tanto a comparação das datas quanto os critérios de elegibilidade foram revisados, a diferença observada não pode ser atribuída exclusivamente à conversão dos timestamps.

## 3. Investigação dos Timestamps de Aprovação dos Pedidos

### 3.1. Identificação de Inconsistências Cronológicas

Um problema adicional de qualidade dos dados foi identificado durante a validação da sequência cronológica dos eventos do ciclo de vida dos pedidos.

De acordo com a sequência operacional esperada, um pedido deve ser aprovado antes de ser encaminhado à transportadora.

Entretanto, foram identificados registros nos quais:

`order_approved_at > order_delivered_carrier_date`

O campo `order_delivered_carrier_date` representa a data e o horário em que o pedido foi entregue à transportadora, e não a data de entrega ao cliente.

Esses registros foram classificados como anomalias cronológicas de timestamps.

As inconsistências observadas não estabelecem necessariamente que os eventos físicos ocorreram na sequência registrada, uma vez que podem refletir divergências no registro ou na sincronização dos eventos.

### 3.2. Investigação Temporal

A investigação analisou progressivamente a distribuição das anomalias em diferentes granularidades temporais:

- Mês
- Data de calendário
- Hora
- Minuto

Essa abordagem permitiu identificar uma concentração de anomalias em uma janela específica de aprovação, em 5 de julho de 2018, entre 16h e 17h.

Uma investigação direcionada foi realizada utilizando um limite temporal inferior inclusivo e um limite temporal superior exclusivo.

A população foi selecionada com base no timestamp de aprovação dos pedidos, sem restringir a data original da compra.

Essa decisão permitiu preservar os pedidos realizados em datas anteriores que poderiam ter sido afetados por um evento comum de registro das aprovações.

### 3.3. População Investigada

| Métrica | Resultado |
|---|---:|
| Total de pedidos aprovados na janela investigada | 634 |
| Pedidos com timestamps de entrega à transportadora ausentes | 2 |
| Pedidos elegíveis para comparação cronológica | 632 |
| Pedidos com anomalias cronológicas | 446 |
| Pedidos sem anomalias cronológicas | 186 |
| Taxa de anomalias entre todos os pedidos selecionados | 70,35% |
| Taxa de anomalias entre os pedidos elegíveis | 70,57% |

Os dois registros com timestamps de entrega à transportadora ausentes foram excluídos da comparação cronológica, pois não era possível avaliar a sequência dos eventos.

A população elegível foi utilizada como denominador nos cálculos subsequentes das taxas de anomalias.

### 3.4. Distribuição das Datas de Compra

Os pedidos incluídos na janela de aprovação investigada tiveram origem em compras realizadas entre 29 de junho e 5 de julho de 2018.

A presença de pedidos realizados em diferentes datas de calendário dentro de uma mesma janela de aprovação sugere que a concentração não estava exclusivamente associada às compras realizadas em 5 de julho.

Essa observação fundamentou uma investigação adicional sobre um possível acúmulo ou atraso no registro dos eventos de aprovação.

### 3.5. Distribuição das Datas de Entrega à Transportadora

Os 446 pedidos anômalos foram investigados de acordo com suas respectivas datas registradas de entrega à transportadora.

| Data de entrega à transportadora | Pedidos anômalos |
|---|---:|
| 3 de julho de 2018 | 51 |
| 4 de julho de 2018 | 180 |
| 5 de julho de 2018 | 215 |
| Total | 446 |

Entre os pedidos anômalos:

- 231 pedidos (51,79%) apresentaram registros de entrega à transportadora em datas de calendário anteriores à data de aprovação.
- 215 pedidos (48,21%) apresentaram registros de entrega à transportadora na mesma data de calendário da aprovação.

As anomalias registradas em datas anteriores demonstram que a inconsistência cronológica não se limitava a pequenas diferenças entre timestamps registrados no mesmo dia.

### 3.6. Análise das Discrepâncias entre Timestamps no Mesmo Dia

As 215 anomalias ocorridas no mesmo dia foram isoladas para avaliar a magnitude das diferenças entre os timestamps registrados de aprovação e entrega à transportadora.

A discrepância foi calculada por meio da seguinte expressão:

`order_approved_at - order_delivered_carrier_date`

Foram calculadas estatísticas descritivas utilizando funções de agregação do PostgreSQL e a função de agregação de conjunto ordenado `PERCENTILE_CONT()`.

| Estatística | Resultado |
|---|---:|
| Pedidos anômalos | 215 |
| Discrepância mínima | 00:13:15 |
| Discrepância máxima | 08:54:36 |
| Discrepância média | 02:54:51 |
| Discrepância mediana | 02:15:07 |

A média superou a mediana em aproximadamente 39 minutos e 44 segundos.

Essa diferença sugere que discrepâncias de maior magnitude podem ter influenciado a média, justificando uma análise mais detalhada da distribuição, em vez da utilização exclusiva de uma única medida de tendência central.

### 3.7. Distribuição de Frequência das Discrepâncias no Mesmo Dia

Uma classificação condicional utilizando a expressão SQL `CASE` foi implementada para agrupar as discrepâncias em intervalos de tempo.

Uma função de janela (window function) foi utilizada para calcular o percentual representado por cada categoria em relação ao total de anomalias ocorridas no mesmo dia.

| Categoria de discrepância | Pedidos anômalos | Percentual |
|---|---:|---:|
| Menos de 1 hora | 21 | 9,77% |
| De 1 a menos de 2 horas | 62 | 28,84% |
| De 2 a menos de 4 horas | 80 | 37,21% |
| De 4 a menos de 6 horas | 36 | 16,74% |
| 6 horas ou mais | 16 | 7,44% |
| Total | 215 | 100,00% |

A distribuição revelou que:

- 90,23% das discrepâncias foram iguais ou superiores a uma hora.
- 66,05% das discrepâncias foram iguais ou superiores a uma hora e inferiores a quatro horas.
- 24,19% das discrepâncias foram iguais ou superiores a quatro horas.
- 7,44% das discrepâncias foram iguais ou superiores a seis horas.

Esses resultados indicam que a maioria das anomalias ocorridas no mesmo dia envolvia diferenças substanciais entre os timestamps, em vez de discrepâncias de apenas alguns minutos.

As categorias foram definidas para fins exploratórios e não representam limites operacionais oficiais ou acordos de nível de serviço (SLAs).

### 3.8. Investigação por Vendedor

**Fontes:**

- `raw.orders`
- `raw.order_items`

Uma investigação por vendedor foi realizada para avaliar se as anomalias estavam concentradas em vendedores específicos ou distribuídas entre os vendedores da população investigada.

As tabelas foram combinadas utilizando um `INNER JOIN` por meio do campo `order_id`.

Como o relacionamento entre pedidos e itens dos pedidos é do tipo um-para-muitos (1:N), a função `COUNT(DISTINCT order_id)` foi utilizada para evitar que múltiplos itens pertencentes ao mesmo pedido inflassem as contagens de pedidos por vendedor.

A agregação condicional foi implementada para calcular o número de pedidos anômalos associados a cada vendedor.

Uma Common Table Expression (CTE) foi utilizada para separar a etapa de agregação do cálculo subsequente da taxa de anomalias.

As métricas resultantes incluíram:

- Identificador do vendedor.
- Total de pedidos elegíveis associados a cada vendedor.
- Total de pedidos anômalos associados a cada vendedor.
- Taxa de anomalias por vendedor.

A consulta retornou 353 registros no nível de granularidade de vendedor.

Tanto as contagens absolutas quanto as taxas relativas de anomalias foram consideradas necessárias, uma vez que vendedores com maiores volumes de pedidos podem naturalmente apresentar contagens absolutas de anomalias mais elevadas.

Pedidos associados a múltiplos vendedores podem contribuir para as métricas de mais de um vendedor. Consequentemente, as contagens de pedidos por vendedor não são necessariamente aditivas no nível global de pedidos.

### 3.9. Hipótese de Investigação

A concentração temporal das anomalias de aprovação, a presença de compras realizadas em diferentes datas de calendário e a magnitude das discrepâncias entre os timestamps são compatíveis com um possível acúmulo (backlog) ou atraso no registro dos eventos de aprovação dos pedidos.

Entre as possíveis explicações, destacam-se:

- Atraso na sincronização entre sistemas operacionais.
- Processamento em lote de registros de aprovação acumulados.
- Registro tardio de eventos de aprovação previamente concluídos.
- Inconsistências na integração entre informações de pagamento e logística.

Essas explicações representam hipóteses de investigação, e não causas-raiz confirmadas.

As evidências disponíveis não permitem estabelecer se as inconsistências tiveram origem no fluxo operacional, no processo de registro dos eventos ou na integração subsequente dos dados.

### 3.10. Decisão de Tratamento dos Dados

Todos os timestamps originais de aprovação e entrega à transportadora serão preservados no schema `raw`.

As inconsistências cronológicas serão sinalizadas na camada de staging para garantir a rastreabilidade e permitir análises subsequentes.

Os registros afetados serão excluídos dos cálculos de duração operacional quando os timestamps inconsistentes produzirem resultados inválidos ou potencialmente enganosos.

Entretanto, esses registros permanecerão disponíveis para análises que não dependam da relação cronológica entre a aprovação do pedido e sua entrega à transportadora.

Nenhum timestamp será corrigido, substituído ou imputado sem evidências que justifiquem tais alterações.

## 4. Implicações Analíticas e de Negócio

As inconsistências identificadas podem comprometer a confiabilidade dos indicadores de desempenho operacional, particularmente aqueles relacionados a:

- Tempo de processamento da aprovação dos pedidos.
- Tempo entre a aprovação e a entrega à transportadora.
- Desempenho dos vendedores no processamento e encaminhamento dos pedidos.
- Identificação de gargalos operacionais.
- Monitoramento do desempenho das entregas.

A atribuição incorreta das anomalias de timestamps a vendedores específicos poderia resultar em avaliações de desempenho equivocadas e decisões operacionais inadequadas.

A investigação estabelece uma base para a definição de critérios de elegibilidade específicos para cada métrica, a implementação de sinalizadores de qualidade dos dados e a priorização de investigações adicionais sobre possíveis problemas de integração entre sistemas.

O tratamento proposto preserva o valor analítico dos campos não afetados, ao mesmo tempo que impede que timestamps não confiáveis distorçam os indicadores de desempenho relevantes.

## 5. Limitações

O conjunto de dados não disponibiliza:

- Timestamps de cancelamento.
- Motivos de cancelamento.
- Logs de eventos dos sistemas.
- Logs de processamento ou sincronização das aprovações.
- Registros históricos de modificações dos timestamps.
- Informações sobre a arquitetura interna de integração dos sistemas.

Portanto, as causas subjacentes das inconsistências identificadas não podem ser estabelecidas de forma conclusiva.

A janela de concentração das aprovações foi selecionada para uma investigação direcionada e não deve ser considerada representativa de todo o conjunto de dados.

As taxas de anomalias por vendedor calculadas dentro dessa janela não devem ser interpretadas como indicadores históricos de desempenho dos vendedores.

Os resultados fundamentam investigações complementares e decisões de tratamento da qualidade dos dados, mas não estabelecem responsabilidade operacional ou a ocorrência confirmada de uma falha sistêmica.

## 6. Referências SQL

**Validação dos dados:**

`sql/analysis/01_data_validation.sql`

**Investigação da qualidade dos dados:**

`sql/analysis/02_data_quality_checks.sql`

**Otimização do desempenho das consultas e validação da consistência dos resultados:**

`sql/analysis/03_performance_optimization.sql`