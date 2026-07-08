-- Cannot use {{ source('cordis', 'project') }} here: dbt-duckdb's external_location
-- mechanism runs str.format_map() on the source string, which chokes on the DuckDB
-- columns={'key': 'type'} dict syntax needed to bypass the CSV sniffer. The sniffer
-- fails because the objective field contains unescaped double-quotes. Referencing the
-- file directly in SQL avoids both issues — Jinja passes single-brace dicts through.
with source as (
    select * from read_csv(
        'data/raw/project_clean.csv',
        delim=';',
        quote='"',
        escape='"',
        header=true,
        auto_detect=false,
        max_line_size=10000000,
        ignore_errors=true,
        columns={
            'id': 'VARCHAR',
            'acronym': 'VARCHAR',
            'status': 'VARCHAR',
            'title': 'VARCHAR',
            'startDate': 'VARCHAR',
            'endDate': 'VARCHAR',
            'totalCost': 'VARCHAR',
            'ecMaxContribution': 'VARCHAR',
            'topics': 'VARCHAR',
            'ecSignatureDate': 'VARCHAR',
            'frameworkProgramme': 'VARCHAR',
            'masterCall': 'VARCHAR',
            'subCall': 'VARCHAR',
            'fundingScheme': 'VARCHAR',
            'objective': 'VARCHAR',
            'contentUpdateDate': 'VARCHAR',
            'rcn': 'VARCHAR',
            'grantDoi': 'VARCHAR',
            'keywords': 'VARCHAR',
            'Human-validated': 'VARCHAR',
            'legalBasis': 'VARCHAR'
        }
    )
)

select
    -- explicit VARCHAR cast documents that project_id is a categorical key (already VARCHAR
    -- here since the whole file is read as text, but kept explicit to match organizations)
    id::varchar                                                     as project_id,
    acronym,
    status,
    title,
    try_cast(nullif(startDate, '') as date)                         as start_date,
    try_cast(nullif(endDate, '') as date)                           as end_date,
    try_cast(replace(nullif(totalCost, ''), ',', '.') as double)    as total_cost_eur,
    try_cast(replace(nullif(ecMaxContribution, ''), ',', '.') as double) as ec_max_contribution_eur,
    topics,
    try_cast(nullif(ecSignatureDate, '') as date)                   as ec_signature_date,
    frameworkProgramme                                              as framework_programme,
    masterCall                                                      as master_call,
    subCall                                                         as sub_call,
    fundingScheme                                                   as funding_scheme,
    objective,
    -- source value carries a time component (YYYY-MM-DD HH:MM:SS); keep it as a timestamp
    try_cast(nullif(contentUpdateDate, '') as timestamp)            as content_updated_at,
    rcn::varchar                                                    as rcn,
    grantDoi                                                        as grant_doi,
    keywords,
    ("Human-validated" = 'true')                                   as is_human_validated,
    legalBasis                                                      as legal_basis

from source
