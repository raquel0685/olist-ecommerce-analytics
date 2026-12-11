# Relatório de Otimização de Desempenho de Consultas

## 1. Objetivo

Este documento descreve a investigação de desempenho das consultas realizada durante a análise, por vendedor, das anomalias cronológicas de aprovação dos pedidos no Projeto de Análise de Dados de E-commerce da Olist.

Os objetivos foram:

- Avaliar o desempenho de execução das consultas.
- Identificar operações ineficientes de acesso aos dados.
- Investigar o impacto da criação de índices.
- Avaliar a precisão das estimativas de cardinalidade do PostgreSQL.
- Comparar estratégias alternativas de junção.
- Validar que a otimização de desempenho não alterou os resultados analíticos.
- Documentar as decisões de otimização, os trade-offs e as limitações.

## 2. Ambiente Técnico

| Componente | Descrição |
|---|---|
| Sistema gerenciador de banco de dados | PostgreSQL 18 |
| Ferramenta de administração do banco de dados | pgAdmin 4 |
| Editor de código | Visual Studio Code |
| Linguagem de consulta | SQL |
| Análise de planos de execução | `EXPLAIN (ANALYZE, BUFFERS)` |
| Conjunto de dados | Olist Brazilian E-commerce Public Dataset |

### 2.1. Tabelas Envolvidas

| Tabela | Registros | Chave primária |
|---|---:|---|
| `raw.orders` | 99.441 | `order_id` |
| `raw.order_items` | 112.650 | `order_id`, `order_item_id` |

As tabelas apresentam um relacionamento lógico do tipo um-para-muitos (1:N) por meio do campo `order_id`.

## 3. Consulta Analítica

A consulta foi desenvolvida para investigar a distribuição das anomalias cronológicas de aprovação dos pedidos entre os vendedores durante uma janela específica de aprovação.

**Período investigado:**

5 de julho de 2018, das 16h, inclusive, às 17h, exclusive.

**Condição de anomalia:**

```sql
order_approved_at > order_delivered_carrier_date
```

Os pedidos com timestamps de entrega à transportadora ausentes foram excluídos, pois não era possível avaliar sua sequência cronológica.

A consulta analítica incorporou:

- Junções entre múltiplas tabelas.
- Agregação condicional.
- Contagem de pedidos distintos.
- Filtragem por intervalo de timestamps.
- Agrupamento por vendedor.
- Cálculos percentuais.
- Uma Common Table Expression (CTE).

O resultado final apresentou quatro colunas:

| Coluna | Descrição |
|---|---|
| `seller_id` | Identificador único do vendedor |
| `total_orders` | Total de pedidos elegíveis associados ao vendedor |
| `total_anomalous_orders` | Total de pedidos anômalos associados ao vendedor |
| `anomaly_rate_seller` | Percentual de pedidos elegíveis que apresentam anomalias cronológicas |

## 4. Refatoração da Consulta

### 4.1. Consulta Original

A consulta original realizava a agregação condicional e os cálculos percentuais em uma única instrução `SELECT`.

Embora funcionalmente correta, a consulta continha expressões de agregação repetidas, reduzindo sua legibilidade e manutenibilidade.

### 4.2. Common Table Expression

A consulta foi refatorada utilizando uma CTE denominada `seller_metrics`.

A etapa de agregação foi separada do cálculo subsequente da taxa de anomalias.

Essa abordagem melhorou:

- A legibilidade do código.
- A manutenibilidade.
- A separação da lógica analítica.
- A reutilização das métricas calculadas.
- A facilidade de validação.

### 4.3. Avaliação de Desempenho

Ambas as versões foram avaliadas utilizando:

```sql
EXPLAIN (ANALYZE, BUFFERS)
```

| Métrica | Consulta original | Versão com CTE |
|---|---:|---:|
| Tempo de execução | 9,549 ms | 9,651 ms |
| Tempo de planejamento | 0,223 ms | 0,311 ms |
| Custo total estimado | 3382,74 | 3382,74 |
| Acertos em buffers compartilhados | 4.370 | 4.370 |
| Registros resultantes da junção | 726 | 726 |
| Registros resultantes da consulta | 353 | 353 |

O PostgreSQL incorporou a CTE ao plano principal de execução (CTE inlining), em vez de materializá-la como um resultado intermediário independente.

As operações subjacentes de acesso aos dados, junção e agregação permaneceram essencialmente inalteradas.

A diferença observada de 0,102 ms no tempo de execução foi insuficiente para estabelecer uma diferença significativa de desempenho.

**Conclusão:** A CTE foi mantida principalmente por proporcionar maior legibilidade e manutenibilidade, e não por apresentar uma melhoria comprovada na velocidade de execução.

## 5. Investigação do Plano de Execução Inicial

### 5.1. Operações de Acesso aos Dados

O plano de execução inicial incluía:

- Sequential Scan em `raw.orders`.
- Index Scan em `raw.order_items`.
- Nested Loop Join.
- Sort.
- GroupAggregate.
- Sort final.

O índice da chave primária de `raw.order_items` já estava sendo utilizado para recuperar os itens correspondentes aos pedidos.

Entretanto, o PostgreSQL realizava uma varredura sequencial na tabela de pedidos para identificar os registros pertencentes à janela de aprovação investigada.

### 5.2. Eficiência da Filtragem

| Métrica | Registros |
|---|---:|
| Pedidos examinados | 99.441 |
| Pedidos selecionados | 632 |
| Pedidos removidos pela filtragem | 98.809 |
| Percentual de registros descartados | 99,36% |

A consulta necessitava de menos de 1% dos registros da tabela de pedidos.

Essa observação permitiu identificar uma oportunidade de otimização por meio da criação de um índice específico para a coluna de timestamp de aprovação.

### 5.3. Cardinalidade da Junção

| Etapa de processamento | Registros |
|---|---:|
| Pedidos elegíveis | 632 |
| Registros resultantes da junção entre pedidos e itens | 726 |
| Registros adicionais após a junção | 94 |
| Registros finais por vendedor | 353 |

O aumento na quantidade de registros após a junção confirmou a importância de considerar o relacionamento um-para-muitos entre pedidos e itens dos pedidos.

A função `COUNT(DISTINCT order_id)` foi utilizada para evitar que múltiplos itens associados ao mesmo pedido inflassem as contagens de pedidos por vendedor.

## 6. Otimização por Indexação

### 6.1. Investigação dos Índices Existentes

Os índices existentes foram inspecionados utilizando a visão de sistema `pg_indexes` do PostgreSQL.

A investigação identificou índices de chave primária em ambas as tabelas, mas nenhum índice específico para a coluna `order_approved_at`.

### 6.2. Seleção do Índice

A coluna `order_approved_at` foi selecionada para indexação por ser utilizada em um filtro de intervalo temporal de alta seletividade.

Um índice do tipo B-tree foi considerado apropriado por oferecer suporte a comparações por intervalo, incluindo os operadores `>=` e `<` utilizados na consulta analítica.

O seguinte índice foi criado:

```sql
CREATE INDEX IF NOT EXISTS idx_orders_approved_at
ON raw.orders (order_approved_at);
```

### 6.3. Alterações no Plano de Execução

Após a criação do índice, o PostgreSQL substituiu o Sequential Scan em `raw.orders` pelas seguintes operações:

- Bitmap Index Scan.
- Bitmap Heap Scan.

O Bitmap Index Scan identificou os registros pertencentes à janela de aprovação.

O Bitmap Heap Scan recuperou os registros correspondentes na tabela e aplicou a condição de elegibilidade restante.

| Etapa de processamento | Registros |
|---|---:|
| Pedidos identificados por meio do índice | 634 |
| Pedidos excluídos por ausência de timestamps de entrega à transportadora | 2 |
| Pedidos elegíveis | 632 |

### 6.4. Comparação de Desempenho

| Métrica | Antes da indexação | Após a indexação |
|---|---:|---:|
| Tempo de execução | 9,651 ms | 4,615 ms |
| Custo total estimado | 3382,74 | 82,30 |
| Acertos em buffers compartilhados | 4.370 | 3.064 |
| Leituras de buffers compartilhados | 0 | 3 |
| Pedidos removidos pela filtragem | 98.809 | 2 |
| Registros resultantes da junção | 726 | 726 |
| Registros resultantes da consulta | 353 | 353 |

O tempo de execução observado apresentou uma redução de aproximadamente 52,18%.

O custo estimado de execução apresentou uma redução de aproximadamente 97,57%.

Essas medições representam execuções individuais e não devem ser interpretadas como melhorias de desempenho estatisticamente comprovadas.

Entretanto, o plano de execução confirmou que o índice reduziu a necessidade de examinar registros irrelevantes da tabela de pedidos.

## 7. Investigação das Estimativas de Cardinalidade

### 7.1. Identificação dos Erros de Estimativa

Apesar da melhoria na eficiência de acesso aos dados, o PostgreSQL continuava subestimando significativamente a quantidade de pedidos pertencentes à janela de aprovação investigada.

| Métrica | Registros |
|---|---:|
| Pedidos estimados na janela de aprovação | 7 |
| Pedidos efetivamente identificados na janela de aprovação | 634 |
| Fator de subestimação | 90,57 |

Estimativas precisas de cardinalidade são importantes porque o PostgreSQL as utiliza para avaliar estratégias alternativas de execução.

A concentração atípica de timestamps de aprovação identificada durante a investigação de qualidade dos dados sugeriu que a representação estatística existente poderia não capturar adequadamente a distribuição dos valores.

### 7.2. Atualização das Estatísticas da Tabela

As estatísticas da tabela foram atualizadas utilizando:

```sql
ANALYZE raw.orders;
```

Posteriormente, a consulta analítica foi executada novamente utilizando `EXPLAIN (ANALYZE, BUFFERS)`.

| Métrica | Antes do `ANALYZE` | Após o `ANALYZE` |
|---|---:|---:|
| Pedidos estimados na janela de aprovação | 7 | 7 |
| Pedidos efetivamente identificados na janela de aprovação | 634 | 634 |
| Custo total estimado | 82,30 | 90,83 |
| Tempo de execução | 4,615 ms | 4,490 ms |
| Estratégia de junção | Nested Loop | Nested Loop |

A atualização das estatísticas da tabela não produziu uma melhoria significativa na precisão das estimativas de cardinalidade.

A pequena diferença no tempo de execução foi insuficiente para estabelecer uma melhoria adicional de desempenho.

### 7.3. Aumento da Resolução Estatística

A configuração estatística existente foi investigada utilizando:

```sql
SHOW default_statistics_target;
```

A configuração específica da coluna foi inspecionada por meio do catálogo de sistema `pg_attribute` do PostgreSQL.

O valor efetivo do statistics target para a coluna `order_approved_at` era 100.

Um experimento direcionado foi realizado aumentando o statistics target especificamente para a coluna de timestamp de aprovação:

```sql
ALTER TABLE raw.orders
ALTER COLUMN order_approved_at
SET STATISTICS 1000;

ANALYZE raw.orders;
```

O ajuste foi restrito à coluna investigada para evitar custos desnecessários de coleta de estatísticas e planejamento em colunas não relacionadas à investigação.

O valor de 1000 foi selecionado como configuração experimental, e não como uma configuração ideal previamente estabelecida.

### 7.4. Resultados das Estimativas de Cardinalidade

| Métrica | Statistics target 100 | Statistics target 1000 |
|---|---:|---:|
| Pedidos estimados na janela de aprovação | 7 | 566 |
| Pedidos efetivamente identificados na janela de aprovação | 634 | 634 |
| Erro percentual absoluto da estimativa | 98,90% | 10,73% |
| Registros estimados após a junção | 8 | 630 |
| Registros efetivos após a junção | 726 | 726 |
| Estratégia de junção selecionada | Nested Loop | Hash Join |

O aumento do statistics target melhorou substancialmente a precisão das estimativas de cardinalidade.

Esse resultado sustentou a hipótese de que a resolução estatística insuficiente contribuiu para o erro de estimativa original.

Entretanto, a melhoria das estimativas também influenciou a estratégia de execução selecionada pelo PostgreSQL.

## 8. Investigação das Estratégias de Junção

### 8.1. Regressão Inesperada de Desempenho

Após o aumento do statistics target, o PostgreSQL selecionou um Hash Join em substituição ao Nested Loop observado anteriormente.

O novo plano de execução incluía uma varredura sequencial da tabela `raw.order_items`.

| Métrica | Nested Loop anterior | Hash Join inicial |
|---|---:|---:|
| Tempo de execução | 4,490 ms | 54,052 ms |
| Acertos em buffers compartilhados | 3.067 | 1.090 |
| Leituras de buffers compartilhados | 0 | 1.767 |
| Registros resultantes da consulta | 353 | 353 |

Apesar da melhoria substancial das estimativas de cardinalidade, o tempo de execução observado aumentou.

Entretanto, a diferença na quantidade de leituras de buffers compartilhados introduziu uma variável adicional que impediu atribuir a regressão de desempenho exclusivamente à alteração da estratégia de junção.

### 8.2. Investigação dos Efeitos do Cache

A consulta utilizando Hash Join foi executada repetidamente, sem modificar a instrução SQL, os índices ou a configuração estatística.

O objetivo foi reduzir a influência das diferenças nas condições de cache.

| Métrica | Execução 1 | Execução 2 | Execução 3 |
|---|---:|---:|---:|
| Tempo de execução (ms) | 12,373 | 12,503 | 12,291 |
| Tempo de planejamento (ms) | 0,269 | 0,257 | 0,291 |
| Acertos em buffers compartilhados | 2.857 | 2.857 | 2.857 |
| Leituras de buffers compartilhados | 0 | 0 | 0 |
| Registros resultantes da consulta | 353 | 353 | 353 |

**Tempo médio de execução:** 12,389 ms.

**Tempo mediano de execução:** 12,373 ms.

As execuções repetidas demonstraram que o tempo inicial de execução do Hash Join foi substancialmente influenciado pelas condições de cache.

Entretanto, as execuções do Hash Join com dados em cache permaneceram mais lentas do que a execução do Nested Loop observada anteriormente.

Essa observação justificou uma investigação adicional da própria estratégia de execução.

### 8.3. Experimento Controlado de Estratégias de Junção

Para investigar o impacto da estratégia de junção independentemente do statistics target, o valor de 1000 foi mantido.

A utilização de Hash Join foi temporariamente desencorajada por meio de uma configuração do PostgreSQL no nível da sessão:

```sql
SET enable_hashjoin = off;
```

As seguintes condições foram mantidas:

- Consulta analítica idêntica.
- Conjunto de dados idêntico.
- Mesmo índice de timestamp de aprovação.
- Mesmo statistics target.
- Condições comparáveis de cache dos buffers compartilhados.

O PostgreSQL selecionou posteriormente um Nested Loop com acesso indexado à tabela `raw.order_items`.

O ajuste de configuração foi utilizado exclusivamente para fins de diagnóstico.

### 8.4. Benchmark do Nested Loop

O plano de execução alternativo foi avaliado por meio de três execuções repetidas.

| Métrica | Execução 1 | Execução 2 | Execução 3 |
|---|---:|---:|---:|
| Tempo de execução (ms) | 7,924 | 4,606 | 4,544 |
| Tempo de planejamento (ms) | 1,053 | 0,367 | 0,285 |
| Acertos em buffers compartilhados | 3.073 | 3.067 | 3.067 |
| Leituras de buffers compartilhados | 0 | 0 | 0 |
| Buscas no índice | 632 | 632 | 632 |
| Registros resultantes da junção | 726 | 726 | 726 |
| Registros resultantes da consulta | 353 | 353 | 353 |

**Tempo médio de execução:** 5,691 ms.

**Tempo mediano de execução:** 4,606 ms.

O Nested Loop apresentou tempos de execução inferiores aos do Hash Join nas três execuções registradas.

### 8.5. Resultados Comparativos de Desempenho

| Métrica | Hash Join | Nested Loop |
|---|---:|---:|
| Statistics target | 1000 | 1000 |
| Número de execuções repetidas | 3 | 3 |
| Tempo médio de execução | 12,389 ms | 5,691 ms |
| Tempo mediano de execução | 12,373 ms | 4,606 ms |
| Tempo mínimo de execução | 12,291 ms | 4,544 ms |
| Tempo máximo de execução | 12,503 ms | 7,924 ms |
| Leituras de buffers compartilhados | 0 | 0 |
| Registros resultantes da junção | 726 | 726 |
| Registros resultantes da consulta | 353 | 353 |

Com base nos tempos medianos de execução, o Nested Loop apresentou:

- Redução de aproximadamente 62,77% no tempo de execução.
- Fator de aceleração (speedup) de aproximadamente 2,69 vezes.

A mediana foi selecionada como principal estatística comparativa para reduzir a influência da variabilidade das execuções individuais.

Esses resultados são específicos da consulta e do ambiente testados.

### 8.6. Interpretação das Estratégias de Execução

O plano de execução utilizando Hash Join realizou uma varredura sequencial dos 112.650 registros da tabela `raw.order_items`.

Em contrapartida, o Nested Loop realizou 632 buscas utilizando o índice existente da chave primária composta.

Ambas as estratégias produziram 726 registros resultantes da junção e 353 registros finais no nível de vendedor.

O Nested Loop se beneficiou da quantidade relativamente pequena de pedidos elegíveis e da disponibilidade de um índice que permitia a recuperação direcionada dos itens correspondentes.

Embora o PostgreSQL tenha selecionado o Hash Join com base em seu custo estimado de execução, os tempos de execução observados favoreceram o Nested Loop nas condições testadas.

Esse resultado demonstrou que estimativas de cardinalidade mais precisas não garantem necessariamente um melhor desempenho de execução.

## 9. Validação da Equivalência dos Resultados

### 9.1. Objetivo da Validação

Melhorias de desempenho não devem comprometer a correção dos resultados analíticos.

Contagens idênticas de registros resultantes não são suficientes para estabelecer que dois conjuntos de resultados contêm valores idênticos.

Portanto, foi realizada uma comparação no nível dos registros.

### 9.2. Tabelas Temporárias de Resultados

Os resultados analíticos obtidos sob as duas configurações do planejador de consultas foram armazenados em tabelas temporárias específicas da sessão:

- `hash_join_results`
- `nested_loop_results`

| Tabela temporária | Registros |
|---|---:|
| `hash_join_results` | 353 |
| `nested_loop_results` | 353 |

As tabelas temporárias permitiram preservar os resultados para comparação sem modificar o conjunto de dados original.

Os nomes das tabelas identificam as estratégias de execução pretendidas com base nos planos de execução observados anteriormente.

### 9.3. Comparação Bidirecional

O operador de conjuntos SQL `EXCEPT ALL` foi utilizado para comparar os conjuntos de resultados armazenados.

```sql
SELECT *
FROM hash_join_results

EXCEPT ALL

SELECT *
FROM nested_loop_results;
```

Posteriormente, a comparação foi realizada na direção inversa:

```sql
SELECT *
FROM nested_loop_results

EXCEPT ALL

SELECT *
FROM hash_join_results;
```

O operador `EXCEPT ALL` foi selecionado por considerar a multiplicidade dos registros duplicados, em vez de comparar apenas registros distintos.

A realização da comparação em ambas as direções permitiu identificar registros ausentes, adicionais ou divergentes, independentemente do conjunto de resultados em que estivessem presentes.

### 9.4. Resultados da Validação

| Validação | Divergências |
|---|---:|
| Configuração padrão em relação à configuração alternativa | 0 |
| Configuração alternativa em relação à configuração padrão | 0 |

Ambas as comparações retornaram zero registros.

Portanto, foi confirmado que os conjuntos de resultados armazenados continham registros idênticos, incluindo a multiplicidade de eventuais duplicidades.

A validação contemplou as quatro colunas resultantes da consulta analítica.

Dessa forma, foi estabelecida a equivalência dos resultados independentemente da ordenação dos registros.

## 10. Decisões de Otimização

### 10.1. Common Table Expression

A versão utilizando CTE foi mantida por melhorar a legibilidade e a manutenibilidade sem apresentar uma desvantagem significativa de desempenho.

### 10.2. Índice de Timestamp de Aprovação

O índice B-tree na coluna `order_approved_at` foi mantido por permitir a filtragem eficiente de intervalos temporais e reduzir a necessidade de examinar registros irrelevantes da tabela de pedidos.

Sua utilidade deverá ser reavaliada à medida que novas cargas de trabalho analíticas forem desenvolvidas.

### 10.3. Configuração Estatística

O aumento do statistics target para 1000 melhorou substancialmente as estimativas de cardinalidade, mas também influenciou o otimizador a selecionar uma estratégia de execução mais lenta para a consulta investigada.

O experimento demonstrou que a precisão estatística e o desempenho de execução devem ser avaliados separadamente.

A configuração estatística ideal para o conjunto mais amplo de consultas analíticas permanece sujeita a avaliações adicionais.

### 10.4. Configuração do Planejador de Consultas

A configuração de Hash Join foi restaurada após a conclusão do experimento de diagnóstico:

```sql
RESET enable_hashjoin;

SHOW enable_hashjoin;
```

Foi confirmado que a configuração retornou ao valor `on`.

A desativação global de Hash Joins não é recomendada com base nos resultados de uma consulta analítica isolada.

## 11. Resumo dos Resultados de Desempenho

| Experimento | Tempo de execução observado |
|---|---:|
| Consulta original sem índice de timestamp de aprovação | 9,549 ms |
| CTE sem índice de timestamp de aprovação | 9,651 ms |
| CTE após a criação do índice | 4,615 ms |
| CTE após a atualização das estatísticas da tabela | 4,490 ms |
| Hash Join inicial após o aumento do statistics target | 54,052 ms |
| Hash Join com dados em cache — mediana | 12,373 ms |
| Nested Loop com dados em cache — mediana | 4,606 ms |

A investigação demonstrou que:

- A refatoração de consultas não necessariamente melhora a velocidade de execução.
- A indexação direcionada pode reduzir operações desnecessárias de acesso aos dados.
- A atualização das estatísticas não necessariamente resolve erros de estimativa de cardinalidade.
- O aumento da resolução estatística pode melhorar as estimativas de cardinalidade.
- Estimativas de cardinalidade mais precisas não necessariamente produzem planos de execução mais rápidos.
- As condições de cache podem influenciar substancialmente os tempos de execução medidos.
- Estratégias alternativas de execução devem ser avaliadas empiricamente.
- A otimização de desempenho deve ser acompanhada pela validação da correção dos resultados.

## 12. Implicações Analíticas e de Negócio

Consultas analíticas eficientes contribuem para a escalabilidade e a manutenibilidade dos processos de monitoramento da qualidade dos dados.

A investigação estabeleceu uma metodologia para identificar operações ineficientes de execução, avaliar alternativas de otimização e validar a consistência analítica.

Entre as possíveis aplicações, destacam-se:

- Monitoramento recorrente da qualidade dos dados.
- Investigação de outras janelas temporais de anomalias.
- Análises operacionais por vendedor.
- Desenvolvimento de modelos analíticos reutilizáveis.
- Futuras cargas de trabalho relacionadas a dashboards e relatórios.

A investigação de otimização também demonstrou a importância de separar as melhorias técnicas de desempenho da interpretação dos resultados de negócio.

A melhoria da eficiência de execução das consultas não estabelece a causa subjacente das anomalias cronológicas, mas permite que essas anomalias sejam investigadas de maneira mais eficiente.

## 13. Limitações

As medições de desempenho foram obtidas em um ambiente PostgreSQL local, utilizando um conjunto de dados público e estático.

Aplicam-se as seguintes limitações:

- Os tempos de execução podem variar de acordo com o hardware, a atividade do servidor e as condições de cache.
- Os benchmarks repetidos incluíram um número limitado de execuções.
- As comparações iniciais de indexação e atualização de estatísticas foram baseadas em execuções individuais.
- As leituras de buffers compartilhados não representam necessariamente leituras físicas de disco, pois o cache do sistema operacional também pode estar envolvido.
- Os custos estimados de execução são unidades relativas de custo do planejador, e não tempos de execução.
- A janela de aprovação investigada não é necessariamente representativa de outras cargas de trabalho.
- Os custos de manutenção e armazenamento do índice adicional não foram avaliados quantitativamente.
- O impacto mais amplo do aumento do statistics target não foi avaliado em múltiplas consultas analíticas.
- A validação de equivalência estabeleceu a igualdade entre os resultados armazenados, mas não registrou independentemente os planos de execução utilizados durante a criação das tabelas temporárias.
- O plano de execução original, anterior à indexação, não pode ser reproduzido simplesmente executando novamente a consulta após a criação do índice.

Consequentemente, os resultados devem ser interpretados como evidências experimentais específicas da consulta analítica investigada, e não como recomendações universais de otimização de bancos de dados.

## 14. Referências SQL

**Investigação da qualidade dos dados e análise por vendedor:**

`sql/analysis/02_data_quality_checks.sql`

**Investigação de desempenho das consultas e validação da equivalência dos resultados:**

`sql/analysis/03_performance_optimization.sql`

**Documentação relacionada:**

`docs/pt-br/data_quality_report.md`