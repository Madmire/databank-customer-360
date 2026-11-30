-- Un client par ligne : activité transactionnelle à la date de référence (as_of).
-- Deux fenêtres de 90 jours : la récente (as_of - 89 à as_of) et la précédente (as_of - 179 à as_of - 90).
-- Les flags (client actif, baisse d'activité) sont dans le mart, pas ici : on n'agrège que des comptages.

with params as (

    select cast('{{ var("as_of") }}' as date) as as_of

),

txn as (

    select
        t.customer_id,
        t.txn_date,
        t.txn_type,
        t.channel_id,
        ch.channel_group,
        p.as_of
    from {{ ref('fct_transactions') }} t
    join {{ ref('dim_channel') }} ch using (channel_id)
    cross join params p
    where t.txn_date <= p.as_of

),

activity as (

    select
        customer_id,
        count(*) filter (where txn_date > as_of - 90)                                  as txn_90d,
        count(*) filter (where txn_date > as_of - 180 and txn_date <= as_of - 90)      as txn_prev_90d,
        count(*) filter (where channel_group = 'Digital' and txn_date > as_of - 90)    as digital_txn_90d,
        count(*) filter (where txn_type = 'salary_credit' and txn_date > as_of - 90)   as salary_credits_90d,
        count(*) filter (where channel_id = 'CH06' and txn_date > as_of - 90)          as mobile_money_txn_90d,
        max(txn_date)                                                                   as last_txn_date
    from txn
    group by customer_id

)

select
    c.customer_id,
    coalesce(a.txn_90d, 0)              as txn_90d,
    coalesce(a.txn_prev_90d, 0)         as txn_prev_90d,
    coalesce(a.digital_txn_90d, 0)      as digital_txn_90d,
    coalesce(a.salary_credits_90d, 0)   as salary_credits_90d,
    coalesce(a.mobile_money_txn_90d, 0) as mobile_money_txn_90d,
    a.last_txn_date,
    date_sub('day', a.last_txn_date, p.as_of) as days_since_last_txn,
    coalesce(a.digital_txn_90d, 0) * 1.0 / nullif(a.txn_90d, 0) as digital_share_90d

from {{ ref('dim_customer') }} c
left join activity a using (customer_id)
cross join params p