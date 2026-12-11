# Metodologia

## Objetivo Metodológico

Este projeto adota um fluxo completo de análise de dados utilizando PostgreSQL, SQL e Power BI, abrangendo desde a compreensão e validação dos dados até a modelagem analítica, visualização de indicadores e geração de insights de negócio.

A metodologia prioriza a confiabilidade dos dados, a rastreabilidade das decisões analíticas, a validação dos resultados, a eficiência das consultas e a interpretação crítica das evidências.

O desenvolvimento do projeto ocorre de forma incremental, permitindo que os resultados de cada etapa fundamentem as decisões das etapas subsequentes.

# Etapas do Projeto

## 1. Entendimento dos Dados

### 1.1. Exploração Inicial

- Exploração inicial do conjunto de dados.
- Identificação das tabelas e seus respectivos atributos.
- Compreensão do contexto de negócio.
- Identificação das chaves primárias e dos relacionamentos entre tabelas.
- Avaliação da granularidade dos dados.
- Definição preliminar das métricas de negócio.
- Identificação das limitações do conjunto de dados.

### 1.2. Validação Estrutural

A validação estrutural contempla:

- Contagem de registros.
- Verificação da unicidade das chaves primárias.
- Identificação de valores nulos.
- Avaliação dos relacionamentos entre tabelas.
- Identificação de possíveis duplicidades.
- Avaliação da consistência dos tipos de dados.

A compreensão da granularidade e da cardinalidade dos relacionamentos é fundamental para evitar duplicidades e distorções durante a construção das consultas analíticas.

## 2. ETL, Limpeza e Qualidade dos Dados

### 2.1. Arquitetura dos Dados

O projeto adota uma arquitetura organizada em camadas:

| Camada | Finalidade |
|---|---|
| Raw | Armazenamento e preservação dos dados originais |
| Staging | Padronização, tratamento e sinalização de inconsistências |
| Analítica | Disponibilização de dados e métricas para análises e visualizações |

Os arquivos CSV foram importados para o PostgreSQL, constituindo a camada `raw`.

As camadas de staging e analítica serão desenvolvidas progressivamente com base nos requisitos identificados durante as investigações.

### 2.2. Tratamento dos Dados

O tratamento dos dados contempla:

- Avaliação e tratamento contextualizado de valores nulos.
- Padronização dos tipos de dados.
- Identificação e sinalização de inconsistências.
- Validação da integridade cronológica dos eventos.
- Definição de critérios de elegibilidade para indicadores.
- Criação de métricas derivadas.

Os registros originais serão preservados na camada `raw`.

A identificação de uma inconsistência não implica necessariamente a exclusão do registro de todas as análises. As decisões de tratamento serão estabelecidas de acordo com os requisitos de cada métrica.

Valores ausentes ou inconsistentes não serão corrigidos ou imputados sem evidências que fundamentem essas alterações.

### 2.3. Validação das Métricas

As métricas de negócio são avaliadas quanto à sua definição, granularidade, população elegível e interpretação.

Durante a investigação do desempenho das entregas, foram identificadas diferenças entre comparações realizadas com timestamps completos e comparações realizadas com datas de calendário.

A revisão da lógica de cálculo demonstrou a importância de:

- Definir explicitamente os critérios de elegibilidade.
- Selecionar a granularidade temporal adequada.
- Validar os denominadores utilizados nos cálculos.
- Comparar resultados antes e após alterações metodológicas.
- Documentar as implicações das decisões adotadas.

### 2.4. Investigação de Anomalias

A investigação de inconsistências segue uma abordagem progressiva:

1. Identificação da condição de inconsistência.
2. Quantificação dos registros afetados.
3. Avaliação da distribuição temporal.
4. Identificação de concentrações de anomalias.
5. Delimitação da população investigada.
6. Análise detalhada dos registros.
7. Investigação de possíveis padrões e associações.
8. Formulação de hipóteses.
9. Definição de estratégias de tratamento.
10. Documentação das limitações.

As hipóteses são diferenciadas dos resultados confirmados, evitando atribuições causais sem evidências suficientes.

## 3. Modelagem Analítica

### 3.1. Desenvolvimento dos Modelos

A modelagem analítica será desenvolvida a partir das necessidades identificadas durante as etapas de validação e exploração dos dados.

As atividades previstas incluem:

- Criação de tabelas analíticas.
- Construção de views SQL.
- Definição de indicadores-chave de desempenho (KPIs).
- Desenvolvimento de métricas reutilizáveis.
- Definição da granularidade dos modelos.
- Estabelecimento de relacionamentos adequados às análises.

### 3.2. Construção das Consultas Analíticas

As consultas SQL são desenvolvidas considerando a estrutura relacional dos dados e os requisitos de negócio.

Entre as técnicas utilizadas durante as investigações realizadas, destacam-se:

| Técnica SQL | Aplicação |
|---|---|
| `JOIN` | Integração de informações provenientes de múltiplas tabelas |
| `GROUP BY` | Agregação de registros em diferentes níveis de granularidade |
| `COUNT(DISTINCT)` | Prevenção de contagens duplicadas |
| `CASE` | Classificação condicional e identificação de anomalias |
| Agregação condicional | Cálculo de métricas para populações específicas |
| CTE | Organização e separação da lógica analítica |
| Window functions | Cálculo de proporções em relação ao total da população |
| `PERCENTILE_CONT()` | Cálculo da mediana |
| Operações com timestamps | Avaliação de intervalos temporais e inconsistências cronológicas |
| `EXCEPT ALL` | Validação da equivalência entre conjuntos de resultados |

A escolha das técnicas considera a correção dos resultados, a legibilidade, a manutenibilidade e o desempenho das consultas.

### 3.3. Controle da Granularidade

A integração entre tabelas com relacionamentos do tipo um-para-muitos exige atenção especial à multiplicação de registros após operações de junção.

Durante a análise por vendedor, foram utilizadas contagens distintas de pedidos para evitar que múltiplos itens pertencentes ao mesmo pedido inflassem as métricas.

Também foram consideradas as limitações de aditividade dos indicadores quando um mesmo pedido está associado a múltiplos vendedores.

### 3.4. Otimização do Desempenho das Consultas

A avaliação do desempenho das consultas utiliza os recursos de análise de planos de execução do PostgreSQL:

```sql
EXPLAIN (ANALYZE, BUFFERS)
```

A metodologia de otimização contempla:

1. Registro do plano de execução inicial.
2. Identificação das operações de acesso, junção e agregação.
3. Comparação entre cardinalidades estimadas e observadas.
4. Identificação de oportunidades de indexação.
5. Avaliação do impacto da atualização das estatísticas.
6. Investigação da resolução das estatísticas do planejador.
7. Comparação de estratégias alternativas de junção.
8. Execução de benchmarks repetidos.
9. Avaliação da influência das condições de cache.
10. Validação da equivalência dos resultados.
11. Documentação das decisões e limitações.

Durante a investigação realizada, foram avaliadas a criação de um índice B-tree, a atualização das estatísticas, a alteração do statistics target e a comparação entre Hash Join e Nested Loop.

As alterações de configuração do planejador foram utilizadas para fins experimentais e de diagnóstico.

Os resultados de desempenho são interpretados considerando as características específicas da consulta, do conjunto de dados e do ambiente de execução.

### 3.5. Validação da Equivalência dos Resultados

A otimização de consultas deve preservar a correção dos resultados analíticos.

A validação realizada utilizou tabelas temporárias para armazenar os resultados obtidos sob diferentes configurações do planejador.

Os conjuntos de resultados foram comparados utilizando o operador `EXCEPT ALL` em ambas as direções.

Essa abordagem permite identificar registros ausentes, adicionais ou divergentes, considerando também a multiplicidade de registros duplicados.

A equivalência dos resultados é avaliada independentemente da ordenação dos registros.

A comparação dos tempos de execução não substitui a validação da correção dos resultados.

## 4. Análise Exploratória

### 4.1. Análise Temporal

A investigação temporal utiliza diferentes níveis de granularidade para identificar tendências, concentrações e comportamentos atípicos.

Durante a investigação das anomalias de aprovação dos pedidos, foram utilizadas agregações por:

- Mês.
- Data de calendário.
- Hora.
- Minuto.

A redução progressiva da granularidade temporal permitiu delimitar uma janela específica de investigação.

Foram utilizados intervalos temporais com limite inferior inclusivo e limite superior exclusivo, evitando sobreposições entre períodos consecutivos.

A definição da população investigada foi orientada pela pergunta analítica, evitando restrições temporais que pudessem excluir registros relevantes.

### 4.2. Análise Estatística Descritiva

A análise estatística descritiva foi utilizada para avaliar a magnitude e a distribuição das discrepâncias temporais.

As medidas utilizadas incluíram:

- Contagem de observações.
- Valor mínimo.
- Valor máximo.
- Média aritmética.
- Mediana.
- Frequências absolutas.
- Frequências relativas.

A comparação entre média e mediana foi utilizada para investigar possíveis efeitos de valores de maior magnitude sobre as medidas de tendência central.

A distribuição de frequência foi construída utilizando categorias de intervalos temporais definidas para fins exploratórios.

Essas categorias não representam necessariamente limites operacionais oficiais ou acordos de nível de serviço.

### 4.3. Análise Relacional e Segmentação

A integração de múltiplas tabelas permite investigar padrões que não podem ser identificados exclusivamente por meio da análise de uma única fonte.

A investigação por vendedor utilizou informações das tabelas `raw.orders` e `raw.order_items`.

Foram consideradas tanto as contagens absolutas quanto as taxas relativas de anomalias, evitando interpretações baseadas exclusivamente no volume de pedidos.

Os resultados segmentados devem ser interpretados considerando a população investigada, os denominadores utilizados e as limitações dos dados.

### 4.4. Análises de Negócio Previstas

As próximas etapas de análise exploratória contemplarão:

- Análise temporal de vendas.
- Avaliação do desempenho logístico.
- Análise de satisfação dos clientes.
- Análise de cancelamentos.
- Desempenho regional.
- Desempenho dos vendedores.
- Análise de produtos e categorias.
- Análise de pagamentos e receitas.

Essas investigações serão desenvolvidas utilizando os critérios de qualidade e elegibilidade estabelecidos nas etapas anteriores.

## 5. Visualização de Dados

O desenvolvimento dos dashboards será realizado no Power BI após a consolidação dos modelos analíticos e a validação das métricas de negócio.

As visualizações previstas incluem:

- KPIs executivos.
- Análise de vendas.
- Eficiência logística.
- Satisfação dos clientes.
- Desempenho dos vendedores.
- Desempenho regional.
- Monitoramento da qualidade dos dados.

A construção dos dashboards considerará:

- Consistência das definições dos indicadores.
- Clareza na comunicação dos resultados.
- Adequação das visualizações às perguntas de negócio.
- Possibilidade de segmentação e exploração dos dados.
- Rastreabilidade entre as métricas apresentadas e suas fontes.
- Documentação dos critérios de elegibilidade.

## 6. Geração de Insights

### 6.1. Interpretação dos Resultados

A interpretação dos resultados considera o contexto de negócio, a qualidade dos dados e as limitações metodológicas.

Os resultados são classificados de acordo com sua natureza:

| Classificação | Descrição |
|---|---|
| Evidência confirmada | Resultado diretamente sustentado pelos dados e pelas validações realizadas |
| Hipótese | Possível explicação que necessita de investigação adicional |
| Limitação | Restrição que afeta a interpretação ou a abrangência dos resultados |
| Recomendação | Proposta fundamentada nas evidências disponíveis |

A identificação de associações ou concentrações de anomalias não estabelece, isoladamente, uma relação de causalidade.

### 6.2. Recomendações de Negócio

A geração de insights contempla:

- Identificação de possíveis problemas operacionais.
- Identificação de oportunidades de melhoria.
- Avaliação da confiabilidade dos indicadores.
- Priorização de investigações complementares.
- Recomendações estratégicas fundamentadas nos dados.
- Sugestões de melhoria para os processos de negócio.

As recomendações devem ser proporcionais às evidências disponíveis, evitando conclusões que extrapolem a capacidade explicativa do conjunto de dados.

### 6.3. Documentação e Rastreabilidade

As consultas, decisões metodológicas, resultados e limitações são documentados ao longo do desenvolvimento do projeto.

A documentação é mantida em inglês e português brasileiro.

A organização dos scripts SQL e dos relatórios permite acompanhar a evolução das investigações e identificar os procedimentos utilizados na obtenção dos resultados.

Os benchmarks de desempenho documentam as condições experimentais e os resultados históricos observados, sem pressupor que os mesmos tempos de execução serão reproduzidos em outros ambientes.

## 7. Status de Desenvolvimento

O projeto encontra-se em desenvolvimento incremental.

| Etapa | Status |
|---|---|
| Entendimento inicial dos dados | Concluído |
| Importação dos dados para PostgreSQL | Concluído |
| Validação estrutural e exploratória inicial | Concluído |
| Investigação inicial da qualidade dos dados | Concluído |
| Investigação de anomalias cronológicas de aprovação | Concluído |
| Análise estatística das discrepâncias temporais | Concluído |
| Investigação relacional por vendedor | Concluído |
| Investigação de desempenho das consultas | Concluído |
| Validação da equivalência dos resultados | Concluído |
| Implementação integral da camada de staging | Planejado |
| Consolidação dos modelos analíticos | Planejado |
| Análises exploratórias de negócio complementares | Planejado |
| Desenvolvimento dos dashboards no Power BI | Planejado |
| Consolidação das recomendações de negócio | Planejado |

A conclusão das investigações iniciais não implica o encerramento definitivo das atividades de validação e qualidade dos dados. Novas verificações poderão ser necessárias conforme o desenvolvimento das análises.

## 8. Referências Internas

### Documentação

- `docs/pt-br/business_problem.md`
- `docs/pt-br/dataset_overview.md`
- `docs/pt-br/data_dictionary.md`
- `docs/pt-br/data_quality_report.md`
- `docs/pt-br/performance_optimization_report.md`

### Scripts SQL

- `sql/analysis/01_data_validation.sql`
- `sql/analysis/02_data_quality_checks.sql`
- `sql/analysis/03_performance_optimization.sql`