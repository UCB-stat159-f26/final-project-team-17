ENV_NAME = stat159-team17

.PHONY: env all test

# Create or update the project environment.
env:
	conda env update --name $(ENV_NAME) --file environment.yml --prune || conda env create --name $(ENV_NAME) --file environment.yml

# Build the website using the render list in _quarto.yml.
all:
	cd stops && python scripts/process_rq1_data.py && python scripts/process_rq2_data.py
	cd stops && jupyter nbconvert --to notebook --execute --inplace notebooks/rq1_stop_reason_by_race.ipynb notebooks/rq2_stop_time.ipynb
	unset R_HOME; quarto render
	unset R_HOME; Rscript --vanilla report/prepare_figures.R
	unset R_HOME; quarto render index.qmd

# Run the function tests for all four datasets.
test:
	cd calls && Rscript tests/testthat.R
	cd collision && Rscript shared/test_collision_processing.R
	cd crime && Rscript --vanilla tests/testthat.R
	cd stops && python -m pytest -q tests/test_stop_functions.py