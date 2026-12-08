-- Fails on any project row whose columns after objective are shifted — the symptom of
-- scripts/clean_project_csv.py failing to realign a malformed record in project.csv.
-- Every well-placed row has a parseable contentUpdateDate, a numeric rcn, a CORDIS DOI
-- (or none), a known Human-validated value and a legal basis.
select project_id, content_updated_at, rcn, grant_doi, legal_basis
from {{ ref('stg_cordis__projects') }}
where content_updated_at is null
   or not regexp_full_match(rcn, '\d+')
   or (grant_doi <> '' and not starts_with(grant_doi, '10.3030/'))
   or legal_basis is null or legal_basis = ''
