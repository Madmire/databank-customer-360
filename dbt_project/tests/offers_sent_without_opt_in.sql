{{ config(severity='warn') }}

-- Offres envoyées à des clients sans consentement marketing.
-- En warn : c'est une anomalie des données source à documenter, pas une erreur du pipeline.

select o.offer_id, o.customer_id
from {{ ref('fct_offers') }} o
join {{ ref('dim_customer') }} c using (customer_id)
where not c.is_marketing_opt_in