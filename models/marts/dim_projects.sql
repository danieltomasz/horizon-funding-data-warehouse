with source as (
    select * from {{ ref('int_projects') }}
)

select
    project_id,
    acronym,
    status,
    title,
    objective,
    keywords,
    ec_max_contribution_eur  as ec_grant_eur,
    budget_discrepancy_found,
    budget_discrepancy,
    start_date,
    end_date,
    master_call,
    funding_scheme
from source
