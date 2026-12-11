ENV_NAME = stat159-team17

.PHONY: env all test

# Create or update the project environment.
env:
	conda env update --name $(ENV_NAME) --file environment.yml --prune || conda env create --name $(ENV_NAME) --file environment.yml

# Build the website using the render list in _quarto.yml.
all:
	quarto render

# Run the calls for service R tests and the stop data Python tests.
test:
	cd calls && Rscript tests/testthat.R
	python -m pytest -q tests/test_stop_functions.py