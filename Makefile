ENV_NAME = stat159-team17

.PHONY: env all test

# Create or update the project environment.
env:
	conda env update --name $(ENV_NAME) --file environment.yml --prune || conda env create --name $(ENV_NAME) --file environment.yml

# Build the website using the render list in _quarto.yml.
all:
	quarto render

# Run the function tests for all four datasets.
test:
	cd calls && Rscript tests/testthat.R
	cd collision && Rscript shared/test_collision_processing.R
	cd crime && Rscript --vanilla tests/testthat.R
	cd stops && python -m pytest -q tests/test_stop_functions.py