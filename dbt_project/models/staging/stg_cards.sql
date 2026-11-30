-- Une carte par ligne, telle que dans le fichier Excel.

select 
    card_id,
    customer_id,
    account_id,

    card_type,
    card_tier,
    network,
    status,
    cast(issue_date as date) as issue_date,
    cast(expiry_date as date) as expiry_date,


    contactless_flag as is_contactless_enabled,
    ecommerce_enabled as is_ecommerce_enabled,

    monthly_spend_90d_xof

from {{ source('raw', 'cards') }}