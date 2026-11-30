-- Une transaction par ligne.
-- On garde l'horodatage complet et la date seule (clé vers dim_date).
-- signed_amount_xof : positif pour les entrées, négatif pour les sorties, pratique pour sommer un flux net.

select
    txn_id,
    account_id,
    customer_id,
    channel_id,
    cast(txn_datetime as date)  as txn_date,
    txn_datetime,

    txn_type,
    direction,
    merchant_category,
    counterparty_type,
    city,
    is_international,
    is_disputed,

    amount_xof,
    case when direction = 'IN' then amount_xof else -amount_xof end as signed_amount_xof

from {{ ref('stg_transactions') }}