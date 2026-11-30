-- Une agence par ligne, telle que dans le fichier Excel.

select
    branch_id,
    branch_name,
    branch_type,
    city,
    district

from {{ source('raw', 'branches') }}