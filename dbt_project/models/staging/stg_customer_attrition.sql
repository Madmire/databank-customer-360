-- Un client parti par ligne, observé après la date de référence (données synthétiques).

select
    customer_id,
    cast(attrition_date as date) as attrition_date,
    attrition_reason

from {{ source('raw', 'customer_attrition') }}