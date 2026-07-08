with orgs as (
    select * from {{ ref('stg_cordis__organizations') }}
)

select
    organisation_id,
    project_id,
    ec_contribution_eur  as ec_funding,
    role,
    participant_order    as participant_order_in_project
from orgs
-- one row per (org, project, role): source occasionally has the same org in the same role
-- twice with different ec_funding values (source data ambiguity); keep the higher amount.
qualify row_number() over (
    partition by organisation_id, project_id, role
    order by ec_contribution_eur desc
) = 1
