with source as (
    select * from {{ source('cordis', 'organization') }}
)

select
    -- IDs are cast to VARCHAR across all staging models so join keys match and stay
    -- categorical (never used arithmetically). auto_detect types projectID as BIGINT here,
    -- but stg_cordis__projects reads it as VARCHAR — this cast keeps the two joinable.
    projectID::varchar                                      as project_id,
    projectAcronym                                          as project_acronym,
    organisationID::varchar                                 as organisation_id,
    nullif(vatNumber, '')                                   as vat_number,
    name,
    nullif(shortName, '')                                   as short_name,
    -- SME/active are 'true'/'false' strings, not SQL booleans
    (SME = 'true')                                          as is_sme,
    activityType                                            as activity_type,
    nullif(street, '')                                      as street,
    nullif(postCode, '')                                    as post_code,
    city,
    country                                                 as country_code,
    nullif(nutsCode, '')                                    as nuts_code,
    -- geolocation is a "lat,lon" string — split into components in intermediate models
    nullif(geolocation, '')                                 as geolocation,
    nullif(organizationURL, '')                             as organisation_url,
    nullif(contactForm, '')                                 as contact_form_url,
    -- source value carries a time component (YYYY-MM-DD HH:MM:SS); keep it as a timestamp
    try_cast(nullif(contentUpdateDate, '') as timestamp)    as content_updated_at,
    rcn::varchar                                            as rcn,
    -- "order" is a reserved SQL keyword — alias immediately
    "order"                                                 as participant_order,
    role,
    -- money columns arrive as VARCHAR (all_varchar); European decimal comma → point, then cast.
    -- ec_contribution: missing/empty values (e.g. associated partners) are coerced to 0 per request.
    coalesce(try_cast(replace(nullif(ecContribution, ''), ',', '.') as double), 0) as ec_contribution_eur,
    try_cast(replace(nullif(netEcContribution, ''), ',', '.') as double)  as net_ec_contribution_eur,
    try_cast(replace(nullif(totalCost, ''), ',', '.') as double)          as total_cost_eur,
    -- endOfParticipation is a true/false flag (not a date): whether the org left the project early
    (endOfParticipation = 'true')                           as has_ended_participation,
    (active = 'true')                                       as is_active

from source
