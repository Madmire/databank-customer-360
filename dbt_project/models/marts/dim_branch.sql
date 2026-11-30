-- Une agence par ligne : attributs descriptifs uniquement.

select
    branch_id,
    branch_name,
    branch_type,
    city,
    district,
    (city = 'Abidjan') as is_abidjan

from {{ ref('stg_branches') }}