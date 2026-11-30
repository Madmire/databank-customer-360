-- Une interaction de service par ligne.
-- Le canal arrive sous forme de libellé : on le convertit en channel_id avec le seed.

select
    i.interaction_id,
    i.customer_id,
    m.channel_id,
    cast(i.interaction_datetime as date)  as interaction_date,
    i.interaction_datetime,

    i.interaction_type,
    i.topic,
    i.agent_team,
    i.sentiment,
    i.is_resolved,
    i.resolution_time_hours

from {{ ref('stg_interactions') }} i
left join {{ ref('channel_mapping') }} m
    on i.channel_name = m.channel_name