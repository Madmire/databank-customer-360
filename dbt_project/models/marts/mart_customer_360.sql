-- Un client par ligne : vue Customer 360 à la date de référence (as_of).
-- Trois niveaux : base (jointure des agrégats), flags (règles simples), classes (règles qui combinent des flags).
-- Chaque flag important a une raison lisible, pour répondre à « pourquoi ce client est-il signalé ? ».

with base as (

    select
        c.*,                                          -- attributs de dim_customer

        a.txn_90d, a.txn_prev_90d, a.digital_txn_90d, a.salary_credits_90d,
        a.mobile_money_txn_90d, a.last_txn_date, a.days_since_last_txn, a.digital_share_90d,a.sessions_90d, a.last_session_date,

        p.open_accounts, p.savings_accounts, p.dormant_accounts,
        p.total_balance_xof, p.total_avg_balance_90d_xof,
        p.active_cards, p.loans, p.loan_outstanding_xof, p.products_held,

        s.interactions_90d, s.negative_interactions_90d, s.unresolved_interactions_90d,
        s.avg_resolution_hours_90d, s.complaints_12m, s.complaint_severity_12m,
        s.open_complaints, s.max_complaint_severity,

        r.late_loans, r.severely_late_loans, r.watchlist_loans,
        r.max_days_past_due, r.monthly_installments_xof,

        o.offers_received, o.offers_accepted, o.offers_90d, o.last_offer_date,
        o.expected_value_total_xof, o.open_potential_value_xof

    from {{ ref('dim_customer') }} c
    left join {{ ref('int_customer_activity') }}    a using (customer_id)
    left join {{ ref('int_customer_products') }}    p using (customer_id)
    left join {{ ref('int_customer_service') }}     s using (customer_id)
    left join {{ ref('int_customer_credit_risk') }} r using (customer_id)
    left join {{ ref('int_customer_offers') }}      o using (customer_id)

),

thresholds as (

    -- seuil « haute valeur » : percentile des encours de tous les clients
    select quantile_cont(total_balance_xof, {{ var('high_value_percentile') }}) as high_value_balance_xof
    from base

),

flags as (

    select
        b.*,
        t.high_value_balance_xof,

        -- valeur et activité
        (b.open_accounts >= 1 and b.txn_90d >= {{ var('active_min_txn') }})                  as is_active,
        coalesce(b.days_since_last_txn <= {{ var('recent_activity_max_days') }}, false)      as is_recently_active,
        (b.total_balance_xof >= t.high_value_balance_xof)                                    as is_high_value,
        (b.txn_prev_90d >= {{ var('drop_min_prev_txn') }}
            and b.txn_90d < {{ var('activity_drop_ratio') }} * b.txn_prev_90d)               as has_activity_drop,

        -- service et crédit
        (b.open_complaints > 0)                                                              as has_open_complaint,
        (b.negative_interactions_90d > 0)                                                    as has_negative_interaction,
        (b.late_loans > 0)                                                                   as has_payment_delay,

        -- digital et salaire (mesurés sur les transactions, pas sur les flags du profil)
        (b.digital_txn_90d >= {{ var('digital_engaged_min_txn') }})                          as is_digitally_engaged,
        ((b.is_mobile_app_active or b.is_internet_banking_active) and b.digital_txn_90d = 0) as is_digitally_dormant,
        (b.salary_credits_90d >= 1)                                                          as is_salaried,

        -- écarts de produits
        (b.active_cards = 0)                                                                 as lacks_active_card,
        (b.loans = 0)                                                                        as lacks_loan,
        (b.savings_accounts = 0)                                                             as lacks_savings

    from base b
    cross join thresholds t

),

classes as (

    select
        f.*,

        -- actif sur le trimestre mais plus rien depuis 30 jours : ralentissement
        (f.is_active and not f.is_recently_active)                                           as is_slowing_down,

        -- dormant sur les transactions, mais se connecte encore : il consulte sans transiger
        (f.is_digitally_dormant and f.sessions_90d > 0)                                      as is_browsing_only,

        -- dormant et plus aucune connexion : réellement déconnecté
        (f.is_digitally_dormant and f.sessions_90d = 0)                                      as is_digitally_disconnected,

        (f.has_activity_drop or f.has_open_complaint or f.has_negative_interaction)          as is_at_risk,

        (f.is_high_value
            and (f.has_activity_drop or f.has_open_complaint or f.has_negative_interaction)) as is_high_value_at_risk,

        (f.is_marketing_opt_in
            and f.open_accounts >= 1
            and not f.has_payment_delay
            and not f.has_open_complaint
            and (f.lacks_active_card or f.lacks_loan or f.lacks_savings))                    as is_cross_sell_eligible

    from flags f

)

select
    *,

    nullif(concat_ws(', ',
        case when has_activity_drop       then 'baisse activité 90j' end,
        case when has_open_complaint      then 'plainte ouverte' end,
        case when has_negative_interaction then 'interaction négative 90j' end
    ), '') as risk_reasons,

    case
        when not is_cross_sell_eligible then null
        when lacks_loan and is_salaried then 'Personal loan'
        when lacks_active_card          then 'Card'
        when lacks_savings              then 'Savings product'
        when digital_txn_90d = 0        then 'Digital activation'
    end as next_best_offer,

    case
        when not is_cross_sell_eligible then null
        when lacks_loan and is_salaried then 'Salaire crédité sur 90j, aucun prêt, aucun retard de paiement'
        when lacks_active_card          then 'Aucune carte active'
        when lacks_savings              then 'Aucun compte épargne ouvert'
        when digital_txn_90d = 0        then 'Aucune activité digitale sur 90j'
        when digital_txn_90d = 0 and sessions_90d > 0 then 'Se connecte sans transiger sur 90j : activer les paiements'
        when digital_txn_90d = 0                       then 'Aucune connexion ni transaction digitale sur 90j'
    end as next_best_offer_reason

from classes