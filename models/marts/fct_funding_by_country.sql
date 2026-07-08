with funding as (
    select * from {{ ref('fct_funding') }}
),

organisations as (
    select * from {{ ref('dim_organisations') }}
),

joined as (
    select
        organisations.country_code,
        funding.ec_funding
    from funding
    inner join organisations
        on funding.organisation_id = organisations.organisation_id
)

select
    country_code,
    round(sum(ec_funding))::bigint as total_ec_funding
from joined
group by country_code
