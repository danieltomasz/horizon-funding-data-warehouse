# Horizon Funding Data Warehouse

A dbt + DuckDB project building a star-schema analytical warehouse over
[CORDIS](https://cordis.europa.eu) Horizon Europe research-funding data.

## Architecture

```
External CSVs → staging → intermediate → marts
```

| Layer        | Prefix         | Materialization | Purpose                                     |
|--------------|----------------|-----------------|---------------------------------------------|
| Staging      | `stg_`         | view            | Rename/cast raw columns; no business logic  |
| Intermediate | `int_`         | view            | Joins, deduplication, derived fields        |
| Marts        | `fct_`, `dim_` | table           | Star-schema outputs for analysis            |

Final mart models:
- `fct_funding` — one row per project × organization funding relationship
- `dim_organization` — conformed organization dimension
- `dim_country` — country dimension
- `fct_funding_by_country` — total EC funding per organisation's country
- `fct_top_recipient_organisations` — orgs ranked by total funding received, with project count
- `fct_funding_concentration_by_country` — each country's share and cumulative share of total funding (Pareto)
- `fct_funding_by_start_year` — total EC funding aggregated by project start year

## Data Sources

Raw data is from [CORDIS](https://cordis.europa.eu/dataextracts) (Community Research and
Development Information Service), the EU's primary database for Horizon Europe R&D projects.

| File                          | Contents                                                          |
|-------------------------------|-------------------------------------------------------------------|
| `data/raw/project.csv`        | Project metadata: title, EC contribution, start/end dates, status |
| `data/raw/organization.csv`   | Participating orgs: name, country, role, net EC contribution      |

The two source extracts (`project.csv`, `organization.csv`) are committed to the repo, so
it ships with a working dataset (currently the 12 June 2026 extract). The generated
`data/raw/project_clean.csv` is gitignored. To use a newer release, replace the two source
files from the [CORDIS data portal](https://cordis.europa.eu/dataextracts) and rebuild.

**Automatic CSV preprocessing:** `project.csv` must be cleaned by
`scripts/clean_project_csv.py` before DuckDB can read it (a raw read silently drops all but
~23 of 22,528 rows). This runs automatically via a dbt-duckdb plugin
(`scripts/dbt_clean_plugin.py`, registered under `plugins:` in `profiles.yml`): its
`initialize()` hook regenerates `data/raw/project_clean.csv` when `project.csv` is newer
(mtime-guarded). dbt's SQL `on-run-start` hooks can't run Python, hence the plugin. Drop a
fresh extract in `data/raw/` and `dbt build` handles the rest — no manual step.

**External source pattern:** Sources are declared in `models/staging/sources.yml` using
dbt-duckdb's native `meta.external_location` property. This resolves `{{ source(...) }}`
references directly to a DuckDB `read_csv(...)` expression — no persistent view creation
step needed. The `external_root: "."` in `profiles.yml` anchors relative paths to the
project root. Chosen over the `dbt-external-tables` package to avoid an extra dependency
and an explicit `stage_external_sources` step; the tradeoff is that `dbt source freshness`
is unavailable, which is acceptable for static CSV extracts.

## Naming Conventions

- Staging: `stg_<source>__<entity>` (double underscore separates source from entity)
- Intermediate: `int_<verb>_<noun>` (e.g., `int_join_projects_orgs`)
- Facts: `fct_<business_event>`
- Dimensions: `dim_<entity>`
- Booleans: `is_` or `has_` prefix
- Dates: `_date` suffix (DATE type); timestamps: `_at` suffix (TIMESTAMP type)

Raw column names are renamed in staging; downstream models never reference raw names.

## Key Commands

```bash
dbt deps                      # install packages after cloning or changing packages.yml
dbt build                     # run + test all models (preferred over dbt run)
dbt build --select staging    # build only the staging layer
dbt build --select marts      # build only marts
dbt test                      # run tests without rebuilding
```

## Local Setup

1. `pip install dbt-duckdb`
2. The raw CORDIS CSVs are committed under `data/raw/`, so no download is needed for the
   shipped dataset. (To use a newer release, replace `project.csv`/`organization.csv` there.)
3. Tell dbt where to find `profiles.yml` — choose one:
   - Per-command: `dbt build --profiles-dir .`
   - Shell export (add to `.bashrc`/`.zshrc`): `export DBT_PROFILES_DIR=$(pwd)`
4. `dbt build`

`cordis.duckdb` is created automatically in the project root on first run and is gitignored.
