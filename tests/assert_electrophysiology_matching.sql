-- Pins the matching rule in fct_electrophysiology_projects with real edge cases.
-- Each project below matches (or must not match) ONLY through the quirk noted, so a
-- change to the regex or the false-positive list that breaks it fails this test.
with expected (project_id, should_match, reason) as (
    values
        ('101125658', true,  'only match is "iEEG" (intracranial EEG)'),
        ('101167856', true,  'only match is "EEGrhythms" (words run together)'),
        ('101207146', false, 'acronym TREEGut (gut microbiome)'),
        ('101084376', false, 'acronym CEEGS (energy storage)'),
        ('101223504', false, 'lowercase "eeg" only inside another word (Heegaard/Eneegy)')
)

select expected.*
from expected
left join {{ ref('fct_electrophysiology_projects') }} as matched
    on expected.project_id = matched.project_id
where (matched.project_id is not null) <> expected.should_match
