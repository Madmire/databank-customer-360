-- Une transaction par ligne, telle que dans le fichier Excel.

select
    txn_id,
    account_id,
    customer_id,
    channel_id,

    txn_datetime,
    txn_type,
    direction,
    amount_xof,

    merchant_category,
    counterparty_type,
    city,
    is_international,
    is_disputed

from {{ source('raw', 'transactions') }}