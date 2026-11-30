-- Un client par ligne : signaux de retard de paiement à la date de référence (as_of).
-- La source n'a pas d'historique de remboursement : on s'appuie sur days_past_due et le statut du prêt.

with loans as (

    select
        customer_id,
        count(*) filter (where days_past_due > 0)                        as late_loans,
        count(*) filter (where days_past_due >= 30)                      as severely_late_loans,
        count(*) filter (where status in ('Watchlist', 'Delinquent'))    as watchlist_loans,
        max(days_past_due)                                               as max_days_past_due,
        sum(monthly_installment_xof)                                     as monthly_installments_xof
    from {{ ref('stg_loans') }}
    where origination_date <= cast('{{ var("as_of") }}' as date)
    group by customer_id

)

select
    c.customer_id,
    coalesce(l.late_loans, 0)               as late_loans,
    coalesce(l.severely_late_loans, 0)      as severely_late_loans,
    coalesce(l.watchlist_loans, 0)          as watchlist_loans,
    coalesce(l.max_days_past_due, 0)        as max_days_past_due,
    coalesce(l.monthly_installments_xof, 0) as monthly_installments_xof

from {{ ref('dim_customer') }} c
left join loans l using (customer_id)