-- Une ligne par client éligible à une offre recommandée, avec le revenu annuel estimé.
-- Les revenus viennent du seed product_catalog : ce sont des hypothèses, pas des données financières.

select
    m.customer_id,
    m.full_name,
    m.segment,
    m.is_high_value,
    m.is_at_risk,
    m.next_best_offer,
    m.next_best_offer_reason,
    c.estimated_annual_revenue_xof

from {{ ref('mart_customer_360') }} m
join {{ ref('product_catalog') }} c
    on c.offer_type = m.next_best_offer
where m.next_best_offer is not null