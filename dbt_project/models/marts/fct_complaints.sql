-- Une plainte escaladée par ligne.
-- days_to_close est vide tant que la plainte est ouverte.

select
    complaint_id,
    customer_id,
    opened_date,
    closed_date,

    status,
    (status = 'Open') as is_open,
    category,
    root_cause,
    severity,
    case severity when 'Low' then 1 when 'Medium' then 2 when 'High' then 3 end as severity_score,

    compensation_xof,
    date_sub('day', opened_date, closed_date) as days_to_close,
    free_text

from {{ ref('stg_complaints') }}