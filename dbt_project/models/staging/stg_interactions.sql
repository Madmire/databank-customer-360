-- Une interaction de service par ligne, telle que dans le fichier Excel.

select
    interaction_id,
    customer_id,

    interaction_datetime,
    channel                  as channel_name,   -- libellé texte, pas une clé (voir le seed de correspondance)
    interaction_type,
    topic,
    agent_team,

    sentiment,
    resolved_flag            as is_resolved,
    resolution_time_hours,
    notes

from {{ source('raw', 'interactions') }}