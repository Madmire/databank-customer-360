-- Une offre commerciale par ligne, telle que dans le fichier Excel.

select
    offer_id,
    customer_id,

    cast(offer_date as date)  as offer_date,
    offer_type,
    product_target,
    channel                   as channel_name,  -- libellé texte, contient « SMS » absent de Channels

    accepted_flag             as is_accepted,
    expected_value_xof

from {{ source('raw', 'offers') }}