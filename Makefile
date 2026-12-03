.PHONY: check check-py check-ts check-tree check-waivers test spell links

RUFF_VER := $(shell grep -m1 '^ruff==' requirements-ci.txt | cut -d= -f3)
MYPY_VER := $(shell grep -m1 '^mypy==' requirements-ci.txt | cut -d= -f3)

check: check-py check-ts check-tree check-waivers spell links
	@echo "all local gates passed"

check-tree:
	python3 scripts/check_tree.py
	python3 scripts/check_version_drift.py
	python3 scripts/check_import_cycles.py
	python3 scripts/check_layer_boundaries.py
	python3 scripts/check_no_any.py
	python3 scripts/check_openapi_breaking.py
	python3 scripts/check_perf_budgets.py
	python3 scripts/check_cardinality.py
	python3 scripts/check_alert_runbooks.py

check-py:
	uvx ruff==$(RUFF_VER) check . --config enforce/python/pyproject.toml
	uvx ruff==$(RUFF_VER) format --check . --config enforce/python/pyproject.toml
	uvx --with types-pyyaml mypy==$(MYPY_VER) scripts/ --config-file enforce/python/pyproject.toml
	python3 scripts/check_waivers.py
	python3 scripts/check_tree.py

check-ts:
	npm run check

check-waivers:
	python3 scripts/check_waivers.py

test:
	python3 -m coverage run -m pytest tests/ -q
	python3 -m coverage report --include="scripts/*,tests/*" --fail-under=90

spell:
	npx cspell --no-progress --fail-fast --config enforce/cspell.yaml "**/*.md"

links:
	@if command -v lychee >/dev/null 2>&1; then lychee --no-progress './*.md' './docs/**/*.md' './checks/**/*.md' './examples/**/*.md' './.github/**/*.md'; else echo "lychee not installed; CI enforces links"; fi

osv:
	@if command -v osv-scanner >/dev/null 2>&1; then osv-scanner scan --lockfile package-lock.json; else echo "osv-scanner not installed; CI enforces"; fi

sbom:
	python3 -m pip install cyclonedx-bom >/dev/null 2>&1 || true
	cyclonedx-py environment -o sbom.json || true
release:
	npm run check
	npx oxfmt --check CHANGELOG.md package.json
	python3 scripts/check_tree.py
	npx cspell --no-progress --fail-fast --config enforce/cspell.yaml "**/*.md"
	@echo "release gates passed"
