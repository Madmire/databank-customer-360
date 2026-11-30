-- Aucune offre recommandée à un client sans consentement marketing.
select customer_id
from {{ ref('mart_customer_360') }}
where next_best_offer is not null and not is_marketing_opt_in