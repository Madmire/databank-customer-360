-- Un client par ligne : offres commerciales reçues à la date de référence (as_of).
-- Le consentement marketing n'est pas géré ici : il sera appliqué dans le mart.

with offers as (

    select
        customer_id,
        count(*)                                                                    as offers_received,
        count(*) filter (where is_accepted)                                         as offers_accepted,
        count(*) filter (where offer_date > cast('{{ var("as_of") }}' as date) - 90) as offers_90d,
        max(offer_date)                                                             as last_offer_date,
        sum(expected_value_xof)                                                     as expected_value_total_xof,
        sum(expected_value_xof) filter (where not is_accepted)                      as open_potential_value_xof
    from {{ ref('fct_offers') }}
    where offer_date <= cast('{{ var("as_of") }}' as date)
    group by customer_id

)

select
    c.customer_id,
    coalesce(o.offers_received, 0)           as offers_received,
    coalesce(o.offers_accepted, 0)           as offers_accepted,
    coalesce(o.offers_90d, 0)                as offers_90d,
    o.last_offer_date,
    coalesce(o.expected_value_total_xof, 0)  as expected_value_total_xof,
    coalesce(o.open_potential_value_xof, 0)  as open_potential_value_xof

from {{ ref('dim_customer') }} c
left join offers o using (customer_id)