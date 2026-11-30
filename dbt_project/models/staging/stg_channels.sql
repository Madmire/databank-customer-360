-- Un canal par ligne, tel que dans le fichier Excel.

select
    channel_id,
    channel_name,
    channel_group,
    description

from {{ source('raw', 'channels') }}
