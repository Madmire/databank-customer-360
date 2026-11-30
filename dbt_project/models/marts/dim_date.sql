-- Un jour par ligne, du 1er janvier 2024 au 31 décembre 2026.
-- La plage dépasse as_of car certaines dates de la source sont postérieures (prêt, carte, plainte clôturée).

with days as (

    select cast(d as date) as date_day
    from generate_series(date '2024-01-01', date '2026-12-31', interval 1 day) as t(d)

)

select
    date_day,
    year(date_day)                    as year,
    quarter(date_day)                 as quarter,
    month(date_day)                   as month,
    monthname(date_day)               as month_name,
    strftime(date_day, '%Y-%m')       as year_month,
    isodow(date_day)                  as day_of_week,   -- 1 = lundi, 7 = dimanche
    dayname(date_day)                 as day_name,
    isodow(date_day) >= 6             as is_weekend

from days