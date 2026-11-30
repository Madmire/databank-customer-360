-- Un prêt par ligne, tel que dans le fichier Excel.

select 
    loan_id,
    customer_id,
    repayment_account_id,


    loan_type,
    cast(origination_date as date) as origination_date,

    principal_xof,
    interest_rate_pct,
    term_months,
    monthly_installment_xof,
    outstanding_balance_xof,

    days_past_due,

    status,
    purpose,
    collateral_flag as has_collateral,
    
    cast(next_due_date as date) as next_due_date,
   
from {{ source('raw', 'loans') }}