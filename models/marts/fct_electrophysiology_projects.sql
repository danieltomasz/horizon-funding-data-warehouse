-- Projects about EEG or electrophysiology, matched as broadly as possible across title,
-- objective and keywords. One row per project.
--
-- What the pattern matches (case matters for EEG):
--   EEG                     uppercase anywhere in a word: EEG, sEEG, iEEG, rsEEG, StereoEEG, EEGs
--   eeg                     any case, but only at a word start: "eeg", "Eeg". Lowercase "eeg"
--                           inside a word is Heegaard, Eneegy, ... — not EEG.
--   electro-?encephalogra   electroencephalography, -gram, -graphic, stereoelectroencephalography
--   electro-?physiolog      electrophysiology, -logical, -logist
-- The whole matched word is kept in matched_terms, so false positives can be audited.

{%- set term_pattern = '\w*(EEG|(?i:\beeg)|(?i:electro-?encephalogra|electro-?physiolog))\w*' %}
{#- ponytail: hand-kept list of project acronyms that merely contain "EEG". Re-check
    matched_terms after loading a new extract and add any new collisions here. #}
{%- set false_positive_terms = ['TREEGut', 'CEEGS'] %}

with projects as (
    select * from {{ ref('dim_projects') }}
),

-- one row per project x searched field; UNPIVOT drops null fields
fields as (
    unpivot (select project_id, title, objective, keywords from projects)
    on title, objective, keywords
    into name field value text
),

-- one row per matched word
terms as (
    select
        project_id,
        field,
        unnest(regexp_extract_all(text, '{{ term_pattern }}')) as term
    from fields
),

matches as (
    select
        project_id,
        list_sort(list(distinct lower(term)))  as matched_terms,
        bool_or(field = 'title')               as has_match_in_title,
        bool_or(field = 'objective')           as has_match_in_objective,
        bool_or(field = 'keywords')            as has_match_in_keywords
    from terms
    where term not in ('{{ false_positive_terms | join("', '") }}')
    group by project_id
),

participants as (
    select
        funding.project_id,
        count(distinct funding.organisation_id)                 as organisation_count,
        list_sort(list(distinct organisations.country_code))    as country_codes
    from {{ ref('fct_funding') }} as funding
    inner join {{ ref('dim_organisations') }} as organisations
        on funding.organisation_id = organisations.organisation_id
    group by funding.project_id
)

select
    projects.project_id,
    projects.acronym,
    projects.title,
    projects.keywords,
    matches.matched_terms,
    matches.has_match_in_title,
    matches.has_match_in_objective,
    matches.has_match_in_keywords,
    projects.status,
    projects.funding_scheme,
    projects.start_date,
    projects.end_date,
    projects.ec_grant_eur,
    participants.organisation_count,
    participants.country_codes
from matches
inner join projects
    on matches.project_id = projects.project_id
left join participants
    on matches.project_id = participants.project_id
