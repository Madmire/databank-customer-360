-- Une plainte escaladée par ligne, telle que dans le fichier Excel.

select
    complaint_id,
    customer_id,

    cast(opened_date as date)  as opened_date,
    cast(closed_date as date)  as closed_date,   -- vide tant que la plainte est ouverte
    status,

    category,
    severity,
    root_cause,
    compensation_xof,
    free_text

from {{ source('raw', 'complaints') }}