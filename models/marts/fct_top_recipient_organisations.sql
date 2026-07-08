with funding as (
    select * from {{ ref('fct_funding') }}
),

organisations as (
    select * from {{ ref('dim_organisations') }}
),

aggregated as (
    select
        funding.organisation_id,
        round(sum(funding.ec_funding))::bigint as total_ec_funding,
        count(distinct funding.project_id) as project_count
    from funding
    group by funding.organisation_id
)

select
    organisations.name as organisation_name,
    organisations.country_code,
    aggregated.total_ec_funding,
    rank() over (order by aggregated.total_ec_funding desc) as funding_rank,
    aggregated.project_count
from aggregated
inner join organisations
    on aggregated.organisation_id = organisations.organisation_id
order by funding_rank
