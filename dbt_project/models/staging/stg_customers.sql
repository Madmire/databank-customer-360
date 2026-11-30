-- Un client par ligne telque dans le fichier source.

select 
    customer_id,
    trim(full_name) as full_name,
    gender,
    cast(date_of_birth as date) as date_of_birth,

    city,
    district,
    occupation,
    segment,
    monthly_income_xof,

    cast(onboarding_date as date) as onboarding_date,
    primary_branch_id as branch_id,
    preferred_channel,


    mobile_app_active        as is_mobile_app_active,
    internet_banking_active  as is_internet_banking_active,
    mobile_money_linked      as is_mobile_money_linked,
    marketing_opt_in           as is_marketing_opt_in,


    kyc_level,
    risk_band,
    marital_status,
    cast(last_contact_date as date) as last_contact_date,


from {{ source('raw', 'customers') }}



