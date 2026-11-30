-- Un client par ligne : produits détenus à la date de référence (as_of).
-- Un produit = un compte ouvert, une carte active ou un prêt.
-- Les cartes et les prêts postérieurs à as_of sont exclus (voir l'audit : 3 cartes et 1 prêt en 2026).

with accounts as (

    select
        customer_id,
        count(*) filter (where status = 'Open')                                    as open_accounts,
        count(*) filter (where status = 'Open' and account_type = 'Savings')       as savings_accounts,
        count(*) filter (where status = 'Dormant')                                 as dormant_accounts,
        coalesce(sum(current_balance_xof) filter (where status = 'Open'), 0)       as total_balance_xof,
        coalesce(sum(avg_balance_90d_xof) filter (where status = 'Open'), 0)       as total_avg_balance_90d_xof
    from {{ ref('dim_account') }}
    group by customer_id

),

cards as (

    select
        customer_id,
        count(*) as active_cards
    from {{ ref('stg_cards') }}
    where status = 'Active'
      and issue_date <= cast('{{ var("as_of") }}' as date)
    group by customer_id

),

loans as (

    select
        customer_id,
        count(*)                      as loans,
        sum(outstanding_balance_xof)  as loan_outstanding_xof
    from {{ ref('stg_loans') }}
    where origination_date <= cast('{{ var("as_of") }}' as date)
    group by customer_id

)

select
    c.customer_id,
    coalesce(a.open_accounts, 0)             as open_accounts,
    coalesce(a.savings_accounts, 0)          as savings_accounts,
    coalesce(a.dormant_accounts, 0)          as dormant_accounts,
    coalesce(a.total_balance_xof, 0)         as total_balance_xof,
    coalesce(a.total_avg_balance_90d_xof, 0) as total_avg_balance_90d_xof,
    coalesce(k.active_cards, 0)              as active_cards,
    coalesce(l.loans, 0)                     as loans,
    coalesce(l.loan_outstanding_xof, 0)      as loan_outstanding_xof,
    coalesce(a.open_accounts, 0) + coalesce(k.active_cards, 0) + coalesce(l.loans, 0) as products_held

from {{ ref('dim_customer') }} c
left join accounts a using (customer_id)
left join cards k using (customer_id)
left join loans l using (customer_id)