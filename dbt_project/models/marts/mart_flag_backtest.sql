-- Une ligne par flag : combien de clients il signale, combien sont partis ensuite, avec quelle efficacité.
-- Les départs sont observés après as_of et simulés : à lire comme une démonstration de méthode.

with customers as (

    select
        m.*,
        (a.customer_id is not null) as has_churned
    from {{ ref('mart_customer_360') }} m
    left join {{ ref('stg_customer_attrition') }} a using (customer_id)

),

flags as (

    select 'is_at_risk' as flag, is_at_risk as flagged, has_churned from customers
    union all
    select 'has_activity_drop', has_activity_drop, has_churned from customers
    union all
    select 'is_slowing_down', is_slowing_down, has_churned from customers
    union all
    select 'has_open_complaint', has_open_complaint, has_churned from customers
    union all
    select 'has_negative_interaction', has_negative_interaction, has_churned from customers
    union all
    select 'is_high_value_at_risk', is_high_value_at_risk, has_churned from customers

),

summary as (

    select
        flag,
        count(*)                                        as customers,
        count(*) filter (where flagged)                 as flagged_customers,
        count(*) filter (where flagged and has_churned) as churned_among_flagged,
        count(*) filter (where has_churned)             as churned_total
    from flags
    group by flag

)

select
    flag,
    flagged_customers,
    churned_among_flagged,
    churned_total,
    round(100.0 * churned_among_flagged / nullif(flagged_customers, 0), 1) as precision_pct,
    round(100.0 * churned_among_flagged / nullif(churned_total, 0), 1)     as recall_pct,
    round((churned_among_flagged * 1.0 / nullif(flagged_customers, 0))
          / (churned_total * 1.0 / customers), 2)                          as lift
from summary
order by flag