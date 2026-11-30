-- Un compte par ligne : attributs descriptifs.
-- Ancienneté calculée à la date de référence (variable as_of).

with accounts as (

    select
        *,
        date_sub('month', cast(open_date as date), cast('{{ var("as_of") }}' as date)) as account_age_months
    from {{ ref('stg_accounts') }}

)

select
    account_id,
    customer_id,
    branch_id,

    account_type,
    currency,
    status,

    open_date,
    account_age_months,
    case
        when account_age_months < 6  then '< 6 mois'
        when account_age_months < 12 then '6-11 mois'
        when account_age_months < 18 then '12-17 mois'
        else '18 mois et +'
    end as account_age_band,

    -- Soldes à la date de référence (pas d'historique dans les données)
    current_balance_xof,
    avg_balance_90d_xof,
    overdraft_limit_xof,

    -- Flag déclaré, peu fiable (voir l'audit : 173 crédits de salaire sur comptes non marqués)
    is_salary_domiciled

from accounts