select organisation_id, project_id, role
from {{ ref('fct_funding') }}
group by organisation_id, project_id, role
having count(*) > 1
