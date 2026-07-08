with orgs as (
    select * from {{ ref('stg_cordis__organizations') }}
),

deduped as (
    select
        organisation_id,
        name,
        short_name,
        is_sme,
        activity_type,
        -- strip trailing comma artifact, then title-case via macro (DuckDB has no initcap).
        -- title_case() capitalises after spaces and hyphens, so Esch-Sur-Alzette is correct.
        {{ title_case("regexp_replace(trim(city), ',\\s*$', '')") }} as city,
        country_code,
        -- split "lat,lon" string into typed columns; try_cast handles NULL/empty geolocation
        try_cast(split_part(geolocation, ',', 1) as double) as geo_latitude,
        try_cast(split_part(geolocation, ',', 2) as double) as geo_longitude
    from orgs
    -- one row per organisation: take the most-recently-updated record across all project appearances
    qualify row_number() over (
        partition by organisation_id
        order by content_updated_at desc
    ) = 1
)

select * from deduped
