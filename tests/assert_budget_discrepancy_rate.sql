select 1 as failing_row
where (
    select
        count(*) filter (where budget_discrepancy_found = true)::double
        / nullif(count(*), 0)
    from {{ ref('dim_projects') }}
) > 0.01
