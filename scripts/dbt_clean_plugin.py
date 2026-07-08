"""
dbt-duckdb plugin that runs the project.csv cleaning step automatically.

dbt's native on-run-start hooks execute SQL, so they cannot invoke a Python script.
A dbt-duckdb *plugin*, however, has its ``initialize`` method called when the DuckDB
connection is opened — before any model runs. We use that as a pre-build hook to keep
data/raw/project_clean.csv in sync with data/raw/project.csv, so the cleaned file can
never silently go stale (a stale copy would cause DuckDB to read almost no rows).

Wired up in profiles.yml:

    module_paths: ["."]           # puts the project root on sys.path so this imports
    plugins:
      - module: scripts.dbt_clean_plugin

The regeneration is guarded by mtime (see clean_if_stale), so this is a cheap stat check
on every dbt command and only rewrites the file when project.csv actually changes.
"""

from typing import Any, Dict

from dbt.adapters.duckdb.plugins import BasePlugin

from scripts.clean_project_csv import clean_if_stale


class Plugin(BasePlugin):
    def initialize(self, plugin_config: Dict[str, Any]) -> None:
        status = clean_if_stale()
        print(f"[clean_project_csv] {status}")
