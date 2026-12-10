CONTAINER_ENGINE ?= $(shell command -v apptainer 2>/dev/null || command -v singularity 2>/dev/null || echo apptainer)
SIF_DIR ?= .
BUILD_FLAGS ?=

ALIGNER_TOOLKIT_SIF        := aligner_toolkit_1.1.sif
BEDTOOLS_SIF               := bedtools_2.31.1.sif
BOWTIE2_SIF                := bowtie2_2.5.4.sif
DEEPTOOLS_SIF              := deeptools_3.5.6.sif
FITHICHIP_SIF              := fithichip_11.0.sif
MEME_SIF                   := meme_5.5.8.sif
MEME_MPI_SIF               := meme_5.5.8_mpi.sif
RNASEQ_TOOLKIT_SIF         := rnaseq_toolkit_1.0.sif
SCRIPTMANAGER_SAMTOOLS_SIF := scriptmanager_samtools_1.3.sif

CONTAINERS := \
	aligner_toolkit \
	bedtools \
	bowtie2 \
	deeptools \
	fithichip \
	meme \
	meme_mpi \
	rnaseq_toolkit \
	scriptmanager_samtools

ALL_SIFS := \
	$(ALIGNER_TOOLKIT_SIF) \
	$(BEDTOOLS_SIF) \
	$(BOWTIE2_SIF) \
	$(DEEPTOOLS_SIF) \
	$(FITHICHIP_SIF) \
	$(MEME_SIF) \
	$(MEME_MPI_SIF) \
	$(RNASEQ_TOOLKIT_SIF) \
	$(SCRIPTMANAGER_SAMTOOLS_SIF)

.PHONY: help list lint build-all test-all test-bedtools clean $(CONTAINERS)

help:
	@echo "EGC-containers build and validation targets"
	@echo ""
	@echo "Usage:"
	@echo "  make lint                              Validate .def syntax, naming, and READMEs"
	@echo "  make list                              List all container build targets and versioned .sif outputs"
	@echo "  make <container>                       Build versioned <SIF_DIR>/<container>_<version>.sif"
	@echo "  make build-all                         Build all 9 versioned container .sif images"
	@echo "  make test-bedtools                     Run %test + toy-data functional test on $(BEDTOOLS_SIF)"
	@echo "  make test-all                          Run %test on every built .sif in SIF_DIR"
	@echo "  make clean                             Remove built .sif files in SIF_DIR"
	@echo ""
	@echo "Variables:"
	@echo "  CONTAINER_ENGINE=$(CONTAINER_ENGINE)"
	@echo "  SIF_DIR=$(SIF_DIR)"
	@echo "  BUILD_FLAGS=$(BUILD_FLAGS)  (e.g., BUILD_FLAGS=--fakeroot)"

list:
	@printf '%s\n' $(ALL_SIFS)

lint:
	python3 scripts/validate_defs.py

aligner_toolkit:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(ALIGNER_TOOLKIT_SIF) aligner_toolkit/aligner_toolkit_1.1.def

bedtools:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(BEDTOOLS_SIF) bedtools/bedtools_2.31.1.def

bowtie2:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(BOWTIE2_SIF) bowtie2/bowtie2_2.5.4.def

deeptools:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(DEEPTOOLS_SIF) deeptools/deeptools_3.5.6.def

fithichip:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(FITHICHIP_SIF) fithichip/fithichip_11.0.def

meme:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(MEME_SIF) meme/meme_5.5.8.def

meme_mpi:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(MEME_MPI_SIF) meme/meme_5.5.8_mpi.def

rnaseq_toolkit:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(RNASEQ_TOOLKIT_SIF) rnaseq_toolkit/rnaseq_toolkit_1.0.def

scriptmanager_samtools:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(SCRIPTMANAGER_SAMTOOLS_SIF) scriptmanager_samtools/scriptmanager_samtools_1.3.def

build-all: $(CONTAINERS)

test-bedtools:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_bedtools.sh $(SIF_DIR)/$(BEDTOOLS_SIF)

test-all:
	@set -e; \
	for s in $(ALL_SIFS); do \
		if [ -f "$(SIF_DIR)/$$s" ]; then \
			echo "=== Testing $(SIF_DIR)/$$s ==="; \
			$(CONTAINER_ENGINE) test "$(SIF_DIR)/$$s"; \
		fi; \
	done

clean:
	@for s in $(ALL_SIFS); do \
		rm -f "$(SIF_DIR)/$$s"; \
	done
