-- Un client « haute valeur à risque » doit être à la fois haute valeur et à risque.
select customer_id
from {{ ref('mart_customer_360') }}
where is_high_value_at_risk and not (is_high_value and is_at_risk)