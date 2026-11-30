-- Un client par ligne : attributs descriptifs uniquement, pas de KPI.
-- L'âge est calculé à la date de référence (variable as_of), pas à la date du jour.

with customers as (

    select
        *,
        date_sub('year', cast(date_of_birth as date), cast('{{ var("as_of") }}' as date)) as age
    from {{ ref('stg_customers') }}

)

select
    customer_id,
    full_name,
    gender,
    marital_status,
    age,
    case
        when age < 25 then '18-24'
        when age < 35 then '25-34'
        when age < 45 then '35-44'
        else '45+'
    end as age_band,

    city,
    district,
    occupation,

    segment,
    monthly_income_xof,
    kyc_level,
    risk_band,

    onboarding_date,
    branch_id,
    preferred_channel,

    -- flags déclarés dans le profil : à comparer au comportement réel dans le mart
    is_mobile_app_active,
    is_internet_banking_active,
    is_mobile_money_linked,
    is_marketing_opt_in

from customers