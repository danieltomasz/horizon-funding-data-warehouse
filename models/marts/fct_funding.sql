with source as (
    select * from {{ ref('int_funding') }}
)

select
    organisation_id,
    project_id,
    ec_funding,
    role,
    participant_order_in_project
from source
