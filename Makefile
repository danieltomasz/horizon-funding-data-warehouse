# Usage: make <target>  — `make` alone lists targets.
# Optional vars: SELECT=<dbt selector> (build/run/test), MODEL=<model> (show).

export DBT_PROFILES_DIR := $(CURDIR)
DBT    := uv run dbt
DB     := cordis.duckdb
MODEL  ?= fct_funding_by_country
SEL    := $(if $(SELECT),--select $(SELECT))

.DEFAULT_GOAL := help
.PHONY: help install build run test show ui docs clean

help: ## list targets
	@grep -E '^[a-z]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-8s %s\n", $$1, $$2}'

install: ## create/sync .venv from uv.lock
	uv sync

build: ## materialize + test models (SELECT=marts to limit)
	$(DBT) build $(SEL)

run: ## materialize models, skip tests (SELECT=... to limit)
	$(DBT) run $(SEL)

test: ## run tests only (SELECT=... to limit)
	$(DBT) test $(SEL)

show: ## preview a model: make show MODEL=dim_projects
	$(DBT) show --select $(MODEL) --limit 20

ui: ## open DuckDB UI in browser; close it before `make build` (DuckDB file lock)
	duckdb -ui $(DB)

docs: ## generate + serve dbt docs (lineage graph)
	$(DBT) docs generate && $(DBT) docs serve

clean: ## remove dbt artifacts and the database (rebuilt by `make build`)
	$(DBT) clean
	rm -f $(DB) $(DB).wal
