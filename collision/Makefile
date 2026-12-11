# Invoke from the group root with make -C collision all (or test).
# Software dependencies are supplied by the activated unified group environment.
ifneq ($(strip $(CONDA_PREFIX)),)
export PATH := $(CONDA_PREFIX)/bin:$(PATH)
endif
QUARTO ?= quarto
RSCRIPT ?= Rscript
export R_PROFILE_USER := /dev/null
export R_ENVIRON_USER := /dev/null
export TZ := America/Los_Angeles
ifneq ($(strip $(DENO_DOM_PLUGIN)),)
export QUARTO_DENO_DOM := $(DENO_DOM_PLUGIN)
endif

.PHONY: all test
.NOTPARALLEL:

# The notebook generates all figures and summary CSVs before either narrative.
# Its existing function-testing section also executes the shared tests.
all:
	"$(QUARTO)" render

test:
	"$(RSCRIPT)" --vanilla shared/test_collision_processing.R
