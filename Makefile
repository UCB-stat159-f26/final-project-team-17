ENV_NAME = stat159-team17

.PHONY: env all test

## env: create the conda environment, or update it if it already exists
env:
	conda env update --name $(ENV_NAME) --file environment.yml --prune || conda env create --name $(ENV_NAME) --file environment.yml

## all: run every notebook from top to bottom and build the website in _site/
##      (run inside the environment: conda activate $(ENV_NAME))
all:
	quarto render

## test: run the tests for the functions in calls/R/
test:
	cd calls && Rscript tests/testthat.R
