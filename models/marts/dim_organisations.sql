with source as (
    select * from {{ ref('int_organisations') }}
)

select
    organisation_id,
    name,
    short_name,
    is_sme,
    activity_type,
    city,
    country_code,
    geo_latitude,
    geo_longitude
from source
