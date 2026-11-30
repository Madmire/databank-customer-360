-- Un compte par ligne telque que dans le fichier Excel.

select 
    account_id,
    customer_id,
    
    branch_id,

    account_type,
    currency,
    status,
    cast(open_date as date) as open_date,

    
    branch_id,
    avg_balance_90d_xof,
    current_balance_xof,
    overdraft_limit_xof,
    salary_domiciled_flag   as is_salary_domiciled,
  
from {{ source('raw', 'accounts') }}
