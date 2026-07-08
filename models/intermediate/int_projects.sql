with projects as (
    select * from {{ ref('stg_cordis__projects') }}
),

org_totals as (
    select
        project_id,
        sum(ec_contribution_eur) as org_ec_sum
    from {{ ref('stg_cordis__organizations') }}
    group by project_id
),

final as (
    select
        p.project_id,
        p.acronym,
        p.status,
        p.title,
        p.objective,
        p.keywords,
        p.ec_max_contribution_eur,
        abs(p.ec_max_contribution_eur - coalesce(o.org_ec_sum, 0)) > 20  as budget_discrepancy_found,
        round(abs(p.ec_max_contribution_eur - coalesce(o.org_ec_sum, 0)), 2) as budget_discrepancy,
        p.start_date,
        p.end_date,
        p.master_call,
        p.funding_scheme
    from projects p
    left join org_totals o on p.project_id = o.project_id
)

select * from final
