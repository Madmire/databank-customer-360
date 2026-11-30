-- Un canal par ligne.
-- Le référentiel source ne contient pas SMS, utilisé dans les offres : on l'ajoute ici (CH08).

select
    channel_id,
    channel_name,
    channel_group,
    description,
    (channel_group = 'Digital') as is_digital
from {{ ref('stg_channels') }}

union all

select
    'CH08'                                       as channel_id,
    'SMS'                                        as channel_name,
    'Messaging'                                  as channel_group,
    'Message sortant envoyé au client (offres)'  as description,
    false                                        as is_digital