-- Une session digitale par ligne (données synthétiques : voir generate_digital_sessions.py).

select
    session_id,
    customer_id,
    channel_id,
    session_datetime,
    cast(session_datetime as date)  as session_date,
    duration_seconds,
    screens_viewed,
    led_to_transaction              as has_transaction

from {{ source('raw', 'digital_sessions') }}