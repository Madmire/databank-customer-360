# Dictionnaire de données

Généré par `generate_data_dictionary.py` depuis la base DuckDB et le manifeste dbt.

## Dimensions

Contexte : qui, où, quand, par quel canal.

### `dim_account`

Un compte par ligne. Les soldes sont ceux de la date de référence (pas d'historique dans les données).

| Colonne | Type | Description |
|---|---|---|
| `account_id` | VARCHAR |  |
| `customer_id` | VARCHAR |  |
| `branch_id` | VARCHAR |  |
| `account_type` | VARCHAR |  |
| `currency` | VARCHAR |  |
| `status` | VARCHAR |  |
| `open_date` | DATE |  |
| `account_age_months` | BIGINT |  |
| `account_age_band` | VARCHAR |  |
| `current_balance_xof` | BIGINT |  |
| `avg_balance_90d_xof` | BIGINT |  |
| `overdraft_limit_xof` | BIGINT |  |
| `is_salary_domiciled` | BOOLEAN |  |

### `dim_branch`

Une agence par ligne.

| Colonne | Type | Description |
|---|---|---|
| `branch_id` | VARCHAR |  |
| `branch_name` | VARCHAR |  |
| `branch_type` | VARCHAR |  |
| `city` | VARCHAR |  |
| `district` | VARCHAR |  |
| `is_abidjan` | BOOLEAN |  |

### `dim_channel`

Un canal par ligne, référentiel complété avec SMS (CH08).

| Colonne | Type | Description |
|---|---|---|
| `channel_id` | VARCHAR |  |
| `channel_name` | VARCHAR |  |
| `channel_group` | VARCHAR |  |
| `description` | VARCHAR |  |
| `is_digital` | BOOLEAN |  |

### `dim_customer`

Un client par ligne, avec ses attributs descriptifs. Âge calculé à la date de référence as_of.

| Colonne | Type | Description |
|---|---|---|
| `customer_id` | VARCHAR |  |
| `full_name` | VARCHAR |  |
| `gender` | VARCHAR |  |
| `marital_status` | VARCHAR |  |
| `age` | BIGINT |  |
| `age_band` | VARCHAR |  |
| `city` | VARCHAR |  |
| `district` | VARCHAR |  |
| `occupation` | VARCHAR |  |
| `segment` | VARCHAR |  |
| `monthly_income_xof` | BIGINT |  |
| `kyc_level` | VARCHAR |  |
| `risk_band` | VARCHAR |  |
| `onboarding_date` | DATE |  |
| `branch_id` | VARCHAR |  |
| `preferred_channel` | VARCHAR |  |
| `is_mobile_app_active` | BOOLEAN |  |
| `is_internet_banking_active` | BOOLEAN |  |
| `is_mobile_money_linked` | BOOLEAN |  |
| `is_marketing_opt_in` | BOOLEAN |  |

### `dim_date`

Un jour par ligne, du 2024-01-01 au 2026-12-31.

| Colonne | Type | Description |
|---|---|---|
| `date_day` | DATE |  |
| `year` | BIGINT |  |
| `quarter` | BIGINT |  |
| `month` | BIGINT |  |
| `month_name` | VARCHAR |  |
| `year_month` | VARCHAR |  |
| `day_of_week` | BIGINT |  |
| `day_name` | VARCHAR |  |
| `is_weekend` | BOOLEAN |  |

## Faits

Événements : transactions, interactions, plaintes, offres.

### `fct_complaints`

Une plainte escaladée par ligne.

| Colonne | Type | Description |
|---|---|---|
| `complaint_id` | VARCHAR |  |
| `customer_id` | VARCHAR |  |
| `opened_date` | DATE |  |
| `closed_date` | DATE |  |
| `status` | VARCHAR |  |
| `is_open` | BOOLEAN |  |
| `category` | VARCHAR |  |
| `root_cause` | VARCHAR |  |
| `severity` | VARCHAR |  |
| `severity_score` | INTEGER |  |
| `compensation_xof` | BIGINT |  |
| `days_to_close` | BIGINT |  |
| `free_text` | VARCHAR |  |

### `fct_interactions`

Une interaction de service par ligne.

| Colonne | Type | Description |
|---|---|---|
| `interaction_id` | VARCHAR |  |
| `customer_id` | VARCHAR |  |
| `channel_id` | VARCHAR |  |
| `interaction_date` | DATE |  |
| `interaction_datetime` | TIMESTAMP |  |
| `interaction_type` | VARCHAR |  |
| `topic` | VARCHAR |  |
| `agent_team` | VARCHAR |  |
| `sentiment` | VARCHAR |  |
| `is_resolved` | BOOLEAN |  |
| `resolution_time_hours` | BIGINT |  |

### `fct_offers`

Une offre commerciale par ligne.

| Colonne | Type | Description |
|---|---|---|
| `offer_id` | VARCHAR |  |
| `customer_id` | VARCHAR |  |
| `channel_id` | VARCHAR |  |
| `offer_date` | DATE |  |
| `offer_type` | VARCHAR |  |
| `product_target` | VARCHAR |  |
| `is_accepted` | BOOLEAN |  |
| `expected_value_xof` | BIGINT |  |

### `fct_transactions`

Une transaction par ligne.

| Colonne | Type | Description |
|---|---|---|
| `txn_id` | VARCHAR |  |
| `account_id` | VARCHAR |  |
| `customer_id` | VARCHAR |  |
| `channel_id` | VARCHAR |  |
| `txn_date` | DATE |  |
| `txn_datetime` | TIMESTAMP |  |
| `txn_type` | VARCHAR |  |
| `direction` | VARCHAR |  |
| `merchant_category` | VARCHAR |  |
| `counterparty_type` | VARCHAR |  |
| `city` | VARCHAR |  |
| `is_international` | BOOLEAN |  |
| `is_disputed` | BOOLEAN |  |
| `amount_xof` | BIGINT |  |
| `signed_amount_xof` | BIGINT |  |

## Marts analytiques

Tables prêtes pour l'analyse et le dashboard.

### `mart_customer_360`

Un client par ligne : vue Customer 360 avec indicateurs, flags et raisons.

| Colonne | Type | Description |
|---|---|---|
| `customer_id` | VARCHAR |  |
| `full_name` | VARCHAR |  |
| `gender` | VARCHAR |  |
| `marital_status` | VARCHAR |  |
| `age` | BIGINT |  |
| `age_band` | VARCHAR |  |
| `city` | VARCHAR |  |
| `district` | VARCHAR |  |
| `occupation` | VARCHAR |  |
| `segment` | VARCHAR |  |
| `monthly_income_xof` | BIGINT |  |
| `kyc_level` | VARCHAR |  |
| `risk_band` | VARCHAR |  |
| `onboarding_date` | DATE |  |
| `branch_id` | VARCHAR |  |
| `preferred_channel` | VARCHAR |  |
| `is_mobile_app_active` | BOOLEAN |  |
| `is_internet_banking_active` | BOOLEAN |  |
| `is_mobile_money_linked` | BOOLEAN |  |
| `is_marketing_opt_in` | BOOLEAN |  |
| `txn_90d` | BIGINT |  |
| `txn_prev_90d` | BIGINT |  |
| `digital_txn_90d` | BIGINT |  |
| `salary_credits_90d` | BIGINT |  |
| `mobile_money_txn_90d` | BIGINT |  |
| `last_txn_date` | DATE |  |
| `days_since_last_txn` | BIGINT |  |
| `digital_share_90d` | DOUBLE |  |
| `sessions_90d` | BIGINT |  |
| `last_session_date` | DATE |  |
| `open_accounts` | BIGINT |  |
| `savings_accounts` | BIGINT |  |
| `dormant_accounts` | BIGINT |  |
| `total_balance_xof` | HUGEINT |  |
| `total_avg_balance_90d_xof` | HUGEINT |  |
| `active_cards` | BIGINT |  |
| `loans` | BIGINT |  |
| `loan_outstanding_xof` | HUGEINT |  |
| `products_held` | BIGINT |  |
| `interactions_90d` | BIGINT |  |
| `negative_interactions_90d` | BIGINT |  |
| `unresolved_interactions_90d` | BIGINT |  |
| `avg_resolution_hours_90d` | DOUBLE |  |
| `complaints_12m` | BIGINT |  |
| `complaint_severity_12m` | HUGEINT |  |
| `open_complaints` | BIGINT |  |
| `max_complaint_severity` | INTEGER |  |
| `late_loans` | BIGINT |  |
| `severely_late_loans` | BIGINT |  |
| `watchlist_loans` | BIGINT |  |
| `max_days_past_due` | BIGINT |  |
| `monthly_installments_xof` | HUGEINT |  |
| `offers_received` | BIGINT |  |
| `offers_accepted` | BIGINT |  |
| `offers_90d` | BIGINT |  |
| `last_offer_date` | DATE |  |
| `expected_value_total_xof` | HUGEINT |  |
| `open_potential_value_xof` | HUGEINT |  |
| `high_value_balance_xof` | DOUBLE |  |
| `is_active` | BOOLEAN |  |
| `is_recently_active` | BOOLEAN |  |
| `is_high_value` | BOOLEAN |  |
| `has_activity_drop` | BOOLEAN |  |
| `has_open_complaint` | BOOLEAN |  |
| `has_negative_interaction` | BOOLEAN |  |
| `has_payment_delay` | BOOLEAN |  |
| `is_digitally_engaged` | BOOLEAN |  |
| `is_digitally_dormant` | BOOLEAN |  |
| `is_salaried` | BOOLEAN |  |
| `lacks_active_card` | BOOLEAN |  |
| `lacks_loan` | BOOLEAN |  |
| `lacks_savings` | BOOLEAN |  |
| `is_slowing_down` | BOOLEAN |  |
| `is_browsing_only` | BOOLEAN |  |
| `is_digitally_disconnected` | BOOLEAN |  |
| `is_at_risk` | BOOLEAN |  |
| `is_high_value_at_risk` | BOOLEAN |  |
| `is_cross_sell_eligible` | BOOLEAN |  |
| `risk_reasons` | VARCHAR |  |
| `next_best_offer` | VARCHAR |  |
| `next_best_offer_reason` | VARCHAR |  |

### `mart_flag_backtest`

| Colonne | Type | Description |
|---|---|---|
| `flag` | VARCHAR |  |
| `flagged_customers` | BIGINT |  |
| `churned_among_flagged` | BIGINT |  |
| `churned_total` | BIGINT |  |
| `precision_pct` | DOUBLE |  |
| `recall_pct` | DOUBLE |  |
| `lift` | DOUBLE |  |

### `mart_next_best_offers`

| Colonne | Type | Description |
|---|---|---|
| `customer_id` | VARCHAR |  |
| `full_name` | VARCHAR |  |
| `segment` | VARCHAR |  |
| `is_high_value` | BOOLEAN |  |
| `is_at_risk` | BOOLEAN |  |
| `next_best_offer` | VARCHAR |  |
| `next_best_offer_reason` | VARCHAR |  |
| `estimated_annual_revenue_xof` | INTEGER |  |
