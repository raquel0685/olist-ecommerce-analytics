# Visão Geral do Dataset

Este projeto utiliza o Brazilian E-Commerce Public Dataset da Olist, disponível no Kaggle.

O dataset contém informações de aproximadamente 100 mil pedidos de e-commerce realizados entre 2016 e 2018 em diversos marketplaces brasileiros.

Os dados incluem:
- informações de clientes
- pedidos
- produtos
- vendedores
- pagamentos
- avaliações
- geolocalização
- informações de entrega

# Características do Dataset

- Dataset relacional
- Múltiplas tabelas interconectadas
- Estrutura transacional real
- Adequado para projetos de SQL e Business Intelligence

# Principais Tabelas

## orders
Contém informações do ciclo de vida dos pedidos:
- status do pedido
- datas de compra
- datas de entrega
- previsão de entrega

## order_items
Contém informações dos itens vendidos:
- produtos
- vendedores
- preços
- valores de frete

## customers
Informações de identificação e localização dos clientes.

## products
Metadados e categorias dos produtos.

## sellers
Informações de identificação e localização dos vendedores.

## order_payments
Métodos de pagamento e parcelamentos.

## order_reviews
Notas e comentários de avaliações dos clientes.

# Potencial Analítico

O dataset permite análises relacionadas a:
- performance de vendas
- eficiência logística
- satisfação do cliente
- desempenho de vendedores
- análise regional
- operações de entrega
- comportamento de pagamento

# Limitações

- Dados limitados à amostra disponibilizada pela Olist
- Não há histórico completo de lifetime dos clientes
- Existem valores nulos em campos de entrega e avaliações
- Categorias de produtos precisam de tradução