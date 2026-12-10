# Diagramme de modélisation

Schéma en étoile : les dimensions décrivent le contexte, les faits enregistrent les événements, les marts assemblent le tout pour l'analyse.

## Relations entre les tables

```mermaid
erDiagram
    dim_account ||--o{ fct_transactions : "account_id"
    dim_branch ||--o{ dim_account : "branch_id"
    dim_branch ||--o{ dim_customer : "branch_id"
    dim_channel ||--o{ fct_interactions : "channel_id"
    dim_channel ||--o{ fct_offers : "channel_id"
    dim_channel ||--o{ fct_transactions : "channel_id"
    dim_customer ||--o{ dim_account : "customer_id"
    dim_customer ||--o{ fct_complaints : "customer_id"
    dim_customer ||--o{ fct_interactions : "customer_id"
    dim_customer ||--o{ fct_offers : "customer_id"
    dim_customer ||--o{ fct_transactions : "customer_id"
    dim_date ||--o{ fct_complaints : "date_day"
    dim_date ||--o{ fct_interactions : "date_day"
    dim_date ||--o{ fct_offers : "date_day"
    dim_date ||--o{ fct_transactions : "date_day"
```

## Flux de données

```mermaid
flowchart LR
    A[Excel + CSV simulés] --> B[raw : DuckDB]
    B --> C[staging : vues]
    C --> D[intermediate : int_customer_*]
    D --> E[marts : dim_, fct_, mart_]
    E --> F[Copie lecture seule]
    F --> G[Superset]
    E --> H[MetricFlow : 21 métriques]
    E --> I[Serveur MCP]
```
