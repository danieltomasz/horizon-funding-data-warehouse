with funding as (
    select * from {{ ref('fct_funding') }}
),

projects as (
    select * from {{ ref('dim_projects') }}
),

joined as (
    select
        date_part('year', projects.start_date) as start_year,
        funding.ec_funding
    from funding
    inner join projects
        on funding.project_id = projects.project_id
)

select
    start_year,
    round(sum(ec_funding))::bigint as total_ec_funding
from joined
group by start_year
