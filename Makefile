.DEFAULT_GOAL := all
ENV_NAME ?= stat159-team17

# Ensure child R, Python, and Quarto processes use the activated environment.
ifneq ($(strip $(CONDA_PREFIX)),)
export PATH := $(CONDA_PREFIX)/bin:$(PATH)
endif
QUARTO ?= quarto
RSCRIPT ?= Rscript
PYTHON ?= python3
export R_PROFILE_USER := /dev/null
export R_ENVIRON_USER := /dev/null
export TZ := America/Los_Angeles
ifneq ($(strip $(DENO_DOM_PLUGIN)),)
export QUARTO_DENO_DOM := $(DENO_DOM_PLUGIN)
endif

.PHONY: env all test calls-test check-site clean
.NOTPARALLEL:

## env: create the unified environment, or update it if it already exists.
env:
	conda env update --name $(ENV_NAME) --file environment.yml --prune || conda env create --name $(ENV_NAME) --file environment.yml

## all: test and build each module before the group website reads its outputs.
## Calls notebooks run in the order listed in _quarto.yml, before index.qmd.
all: calls-test
	$(MAKE) -C crime all
	$(MAKE) -C collision all
	$(MAKE) -C stops all
	"$(QUARTO)" render
	$(MAKE) check-site

calls-test:
	cd calls && "$(RSCRIPT)" --vanilla tests/testthat.R

## test: run the four modules' function tests without rendering the website.
test: calls-test
	$(MAKE) -C crime test
	$(MAKE) -C collision test
	$(MAKE) -C stops test

## check-site: validate local page, image, stylesheet, and script links.
check-site:
	"$(PYTHON)" workflow/check_site.py _site

## clean: remove rendered pages and Quarto caches; retain raw data and results.
clean:
	rm -rf _site .quarto crime/reports crime/.quarto collision/reports collision/.quarto stops/reports stops/.quarto
