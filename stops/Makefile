# Run from the repository root with make -C stops all in the team environment.
ifneq ($(strip $(CONDA_PREFIX)),)
export PATH := $(CONDA_PREFIX)/bin:$(PATH)
endif
PYTHON ?= python
QUARTO ?= quarto

# Respect the active deno-dom package rather than a build-machine path that
# some conda-forge Quarto activation scripts leave in QUARTO_DENO_DOM.
ifneq ($(strip $(DENO_DOM_PLUGIN)),)
export QUARTO_DENO_DOM := $(DENO_DOM_PLUGIN)
endif

.PHONY: all test
.NOTPARALLEL:

# --execute is essential for ipynb sources: saved notebook output is not a
# substitute for running the raw-data stage and both research questions.
all: test
	QUARTO_PYTHON="$$($(PYTHON) -c 'import sys; print(sys.executable)')" "$(QUARTO)" render --execute

test:
	$(PYTHON) -m pytest -q tests
