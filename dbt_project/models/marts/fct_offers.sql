-- Une offre commerciale par ligne.
-- offer_type et product_target ne se correspondent pas toujours dans la source
-- (par exemple « Personal loan » avec « Travel Card ») : on garde les deux,
-- le choix de la colonne de référence se fera dans le mart.

select
    o.offer_id,
    o.customer_id,
    m.channel_id,
    o.offer_date,

    o.offer_type,
    o.product_target,
    o.is_accepted,
    o.expected_value_xof

from {{ ref('stg_offers') }} o
left join {{ ref('channel_mapping') }} m
    on o.channel_name = m.channel_name