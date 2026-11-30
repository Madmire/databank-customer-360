-- Un client par ligne : signaux de service à la date de référence (as_of).
-- Interactions : fenêtre de 90 jours. Plaintes : fenêtre de 12 mois, sauf plaintes ouvertes (toute ancienneté).
-- Les plaintes n'ont pas de lien avec les interactions dans la source : on les agrège séparément.

with params as (

    select cast('{{ var("as_of") }}' as date) as as_of

),

interactions as (

    select
        i.customer_id,
        count(*)                                        as interactions_90d,
        count(*) filter (where i.sentiment = 'Negative') as negative_interactions_90d,
        count(*) filter (where not i.is_resolved)        as unresolved_interactions_90d,
        avg(i.resolution_time_hours)                    as avg_resolution_hours_90d
    from {{ ref('fct_interactions') }} i
    cross join params p
    where i.interaction_date <= p.as_of
      and i.interaction_date >  p.as_of - 90
    group by i.customer_id

),

complaints as (

    select
        c.customer_id,
        count(*) filter (where c.opened_date > p.as_of - 365)             as complaints_12m,
        sum(c.severity_score) filter (where c.opened_date > p.as_of - 365) as complaint_severity_12m,
        -- ouverte à la date de référence : pas encore clôturée, ou clôturée après as_of
        count(*) filter (where c.closed_date is null or c.closed_date > p.as_of) as open_complaints,
        max(c.severity_score)                                              as max_complaint_severity
    from {{ ref('fct_complaints') }} c
    cross join params p
    where c.opened_date <= p.as_of
    group by c.customer_id

)

select
    c.customer_id,
    coalesce(i.interactions_90d, 0)            as interactions_90d,
    coalesce(i.negative_interactions_90d, 0)   as negative_interactions_90d,
    coalesce(i.unresolved_interactions_90d, 0) as unresolved_interactions_90d,
    i.avg_resolution_hours_90d,
    coalesce(k.complaints_12m, 0)              as complaints_12m,
    coalesce(k.complaint_severity_12m, 0)      as complaint_severity_12m,
    coalesce(k.open_complaints, 0)             as open_complaints,
    coalesce(k.max_complaint_severity, 0)      as max_complaint_severity

from {{ ref('dim_customer') }} c
left join interactions i using (customer_id)
left join complaints k using (customer_id)