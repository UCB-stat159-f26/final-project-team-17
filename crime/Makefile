ENV_NAME ?= stat159-crime
# Keep every subprocess in the active environment, even when a host has placed
# system R/Python directories ahead of conda's bin directory in PATH.
ifneq ($(strip $(CONDA_PREFIX)),)
export PATH := $(CONDA_PREFIX)/bin:$(PATH)
endif
QUARTO ?= $(if $(shell command -v quarto 2>/dev/null),quarto,$(if $(wildcard ../work/quarto/bin/quarto),../work/quarto/bin/quarto,quarto))
RSCRIPT ?= Rscript
PYTHON ?= python3
# Avoid accidental reuse of user .RData or startup scripts.
export R_PROFILE_USER := /dev/null
export R_ENVIRON_USER := /dev/null
export TZ := America/Los_Angeles
# Use deno-dom's activated library path. Some conda-forge Quarto builds retain
# a build-machine path in QUARTO_DENO_DOM; no machine-specific path belongs here.
ifneq ($(strip $(DENO_DOM_PLUGIN)),)
export QUARTO_DENO_DOM := $(DENO_DOM_PLUGIN)
endif

.PHONY: env check-data test analysis verify-results report all
.NOTPARALLEL:

env:
	conda env update --name $(ENV_NAME) --file environment.yml --prune || conda env create --name $(ENV_NAME) --file environment.yml

check-data:
	$(PYTHON) scripts/verify_snapshot.py

test:
	$(RSCRIPT) --vanilla tests/testthat.R

analysis: check-data
	$(RSCRIPT) --vanilla scripts/run_analysis.R

# Each analysis notebook calls its corresponding script; the report renders last.
all: check-data test
	"$(QUARTO)" render
	$(MAKE) verify-results

# Regenerate all numeric results before rendering just the main narrative.
report: analysis
	"$(QUARTO)" render final_report_crime_analysis.qmd

# Recompute expected values independently with Python standard-library code.
verify-results:
	$(PYTHON) tests/independent/recompute.py
	$(PYTHON) tests/independent/compare.py
