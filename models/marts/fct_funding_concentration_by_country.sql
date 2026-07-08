with by_country as (
    -- excludes the null-country_code bucket: organisations with no registered country
    -- on file, which per fct_funding_by_country always sum to 0 EC funding anyway.
    select * from {{ ref('fct_funding_by_country') }}
    where country_code is not null
),

ranked as (
    select
        country_code,
        total_ec_funding,
        rank() over (order by total_ec_funding desc) as funding_rank,
        sum(total_ec_funding) over () as grand_total_ec_funding,
        sum(total_ec_funding) over (
            order by total_ec_funding desc
        ) as cumulative_ec_funding
    from by_country
)

select
    country_code,
    total_ec_funding,
    funding_rank,
    round(total_ec_funding / grand_total_ec_funding, 4) as share_of_total_funding,
    round(cumulative_ec_funding / grand_total_ec_funding, 4) as cumulative_share_of_total_funding
from ranked
order by funding_rank
