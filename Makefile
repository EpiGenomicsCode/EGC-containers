CONTAINER_ENGINE ?= $(shell command -v apptainer 2>/dev/null || command -v singularity 2>/dev/null || echo apptainer)
SIF_DIR ?= .
MANIFEST_DIR ?= manifests
GHCR_REGISTRY ?= oras://ghcr.io/epigenomicscode/egc-containers
BUILD_FLAGS ?=
PULL_FLAGS ?=

ALIGNER_TOOLKIT_SIF        := aligner_toolkit_1.1.sif
BEDTOOLS_SIF               := bedtools_2.31.1.sif
BOWTIE2_SIF                := bowtie2_2.5.4.sif
DEEPTOOLS_SIF              := deeptools_3.5.6.sif
DIFF_OMICS_R_SIF           := diff_omics_r_1.0.sif
FITHICHIP_SIF              := fithichip_11.0.sif
MEME_SIF                   := meme_5.5.8.sif
MEME_MPI_SIF               := meme_5.5.8_mpi.sif
PEAK_CALLING_TOOLKIT_SIF   := peak_calling_toolkit_1.0.sif
QC_TRIM_TOOLKIT_SIF        := qc_trim_toolkit_1.0.sif
RNASEQ_TOOLKIT_SIF         := rnaseq_toolkit_1.0.sif
SCRIPTMANAGER_SAMTOOLS_SIF := scriptmanager_samtools_1.3.sif
UCSC_KENT_TOOLKIT_SIF      := ucsc_kent_toolkit_1.0.sif

CONTAINERS := \
	aligner_toolkit \
	bedtools \
	bowtie2 \
	deeptools \
	diff_omics_r \
	fithichip \
	meme \
	meme_mpi \
	peak_calling_toolkit \
	qc_trim_toolkit \
	rnaseq_toolkit \
	scriptmanager_samtools \
	ucsc_kent_toolkit

ALL_SIFS := \
	$(ALIGNER_TOOLKIT_SIF) \
	$(BEDTOOLS_SIF) \
	$(BOWTIE2_SIF) \
	$(DEEPTOOLS_SIF) \
	$(DIFF_OMICS_R_SIF) \
	$(FITHICHIP_SIF) \
	$(MEME_SIF) \
	$(MEME_MPI_SIF) \
	$(PEAK_CALLING_TOOLKIT_SIF) \
	$(QC_TRIM_TOOLKIT_SIF) \
	$(RNASEQ_TOOLKIT_SIF) \
	$(SCRIPTMANAGER_SAMTOOLS_SIF) \
	$(UCSC_KENT_TOOLKIT_SIF)

PULL_TARGETS := $(addprefix pull-,$(CONTAINERS))
TEST_TARGETS := $(addprefix test-,$(CONTAINERS))

.PHONY: help list lint pull-all build-all test-all test-functional-all manifests clean $(CONTAINERS) $(PULL_TARGETS) $(TEST_TARGETS)

help:
	@echo "EGC-containers pull, build, test, and manifest targets"
	@echo ""
	@echo "Usage:"
	@echo "  make lint                              Validate .def syntax, naming, catalog, and READMEs"
	@echo "  make list                              List all 13 versioned .sif outputs"
	@echo "  make pull-<container>                  Pull pre-built .sif from GHCR into SIF_DIR (no root needed)"
	@echo "  make pull-all                          Pull all 13 pre-built .sif images from GHCR into SIF_DIR"
	@echo "  make <container>                       Build versioned <SIF_DIR>/<container>_<version>.sif from .def"
	@echo "  make build-all                         Build all 13 versioned container .sif images"
	@echo "  make test-<container>                  Run %test + toy-data functional test on one container"
	@echo "  make test-functional-all               Run toy-data functional tests on every built .sif in SIF_DIR"
	@echo "  make test-all                          Run %test on every built .sif in SIF_DIR"
	@echo "  make manifests                         Export package manifests from built .sif images to MANIFEST_DIR"
	@echo "  make clean                             Remove built .sif files in SIF_DIR"
	@echo ""
	@echo "Variables:"
	@echo "  CONTAINER_ENGINE=$(CONTAINER_ENGINE)"
	@echo "  SIF_DIR=$(SIF_DIR)"
	@echo "  MANIFEST_DIR=$(MANIFEST_DIR)"
	@echo "  GHCR_REGISTRY=$(GHCR_REGISTRY)"
	@echo "  BUILD_FLAGS=$(BUILD_FLAGS)  (e.g., BUILD_FLAGS=--fakeroot)"
	@echo "  PULL_FLAGS=$(PULL_FLAGS)   (e.g., PULL_FLAGS=--force)"

list:
	@printf '%s\n' $(ALL_SIFS)

lint:
	python3 scripts/validate_defs.py

pull-aligner_toolkit:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(ALIGNER_TOOLKIT_SIF) $(GHCR_REGISTRY)/aligner_toolkit:1.1

pull-bedtools:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(BEDTOOLS_SIF) $(GHCR_REGISTRY)/bedtools:2.31.1

pull-bowtie2:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(BOWTIE2_SIF) $(GHCR_REGISTRY)/bowtie2:2.5.4

pull-deeptools:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(DEEPTOOLS_SIF) $(GHCR_REGISTRY)/deeptools:3.5.6

pull-diff_omics_r:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(DIFF_OMICS_R_SIF) $(GHCR_REGISTRY)/diff_omics_r:1.0

pull-fithichip:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(FITHICHIP_SIF) $(GHCR_REGISTRY)/fithichip:11.0

pull-meme:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(MEME_SIF) $(GHCR_REGISTRY)/meme:5.5.8

pull-meme_mpi:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(MEME_MPI_SIF) $(GHCR_REGISTRY)/meme_mpi:5.5.8

pull-peak_calling_toolkit:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(PEAK_CALLING_TOOLKIT_SIF) $(GHCR_REGISTRY)/peak_calling_toolkit:1.0

pull-qc_trim_toolkit:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(QC_TRIM_TOOLKIT_SIF) $(GHCR_REGISTRY)/qc_trim_toolkit:1.0

pull-rnaseq_toolkit:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(RNASEQ_TOOLKIT_SIF) $(GHCR_REGISTRY)/rnaseq_toolkit:1.0

pull-scriptmanager_samtools:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(SCRIPTMANAGER_SAMTOOLS_SIF) $(GHCR_REGISTRY)/scriptmanager_samtools:1.3

pull-ucsc_kent_toolkit:
	@mkdir -p $(SIF_DIR)
	$(CONTAINER_ENGINE) pull $(PULL_FLAGS) $(SIF_DIR)/$(UCSC_KENT_TOOLKIT_SIF) $(GHCR_REGISTRY)/ucsc_kent_toolkit:1.0

pull-all:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) GHCR_REGISTRY=$(GHCR_REGISTRY) PULL_FLAGS="$(PULL_FLAGS)" bash examples/ub_ccr/pull_all_containers.sh $(SIF_DIR)

aligner_toolkit:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(ALIGNER_TOOLKIT_SIF) aligner_toolkit/aligner_toolkit_1.1.def

bedtools:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(BEDTOOLS_SIF) bedtools/bedtools_2.31.1.def

bowtie2:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(BOWTIE2_SIF) bowtie2/bowtie2_2.5.4.def

deeptools:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(DEEPTOOLS_SIF) deeptools/deeptools_3.5.6.def

diff_omics_r:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(DIFF_OMICS_R_SIF) diff_omics_r/diff_omics_r_1.0.def

fithichip:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(FITHICHIP_SIF) fithichip/fithichip_11.0.def

meme:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(MEME_SIF) meme/meme_5.5.8.def

meme_mpi:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(MEME_MPI_SIF) meme/meme_5.5.8_mpi.def

peak_calling_toolkit:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(PEAK_CALLING_TOOLKIT_SIF) peak_calling_toolkit/peak_calling_toolkit_1.0.def

qc_trim_toolkit:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(QC_TRIM_TOOLKIT_SIF) qc_trim_toolkit/qc_trim_toolkit_1.0.def

rnaseq_toolkit:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(RNASEQ_TOOLKIT_SIF) rnaseq_toolkit/rnaseq_toolkit_1.0.def

scriptmanager_samtools:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(SCRIPTMANAGER_SAMTOOLS_SIF) scriptmanager_samtools/scriptmanager_samtools_1.3.def

ucsc_kent_toolkit:
	$(CONTAINER_ENGINE) build $(BUILD_FLAGS) $(SIF_DIR)/$(UCSC_KENT_TOOLKIT_SIF) ucsc_kent_toolkit/ucsc_kent_toolkit_1.0.def

build-all: $(CONTAINERS)

test-aligner_toolkit:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_aligner_toolkit.sh $(SIF_DIR)/$(ALIGNER_TOOLKIT_SIF)

test-bedtools:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_bedtools.sh $(SIF_DIR)/$(BEDTOOLS_SIF)

test-bowtie2:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_bowtie2.sh $(SIF_DIR)/$(BOWTIE2_SIF)

test-deeptools:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_deeptools.sh $(SIF_DIR)/$(DEEPTOOLS_SIF)

test-diff_omics_r:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_diff_omics_r.sh $(SIF_DIR)/$(DIFF_OMICS_R_SIF)

test-fithichip:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_fithichip.sh $(SIF_DIR)/$(FITHICHIP_SIF)

test-meme:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_meme.sh $(SIF_DIR)/$(MEME_SIF)

test-meme_mpi:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_meme_mpi.sh $(SIF_DIR)/$(MEME_MPI_SIF)

test-peak_calling_toolkit:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_peak_calling_toolkit.sh $(SIF_DIR)/$(PEAK_CALLING_TOOLKIT_SIF)

test-qc_trim_toolkit:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_qc_trim_toolkit.sh $(SIF_DIR)/$(QC_TRIM_TOOLKIT_SIF)

test-rnaseq_toolkit:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_rnaseq_toolkit.sh $(SIF_DIR)/$(RNASEQ_TOOLKIT_SIF)

test-scriptmanager_samtools:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_scriptmanager_samtools.sh $(SIF_DIR)/$(SCRIPTMANAGER_SAMTOOLS_SIF)

test-ucsc_kent_toolkit:
	CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash tests/test_ucsc_kent_toolkit.sh $(SIF_DIR)/$(UCSC_KENT_TOOLKIT_SIF)

test-functional-all:
	@set -e; \
	for target in $(CONTAINERS); do \
		case "$$target" in \
			aligner_toolkit)        sif="$(ALIGNER_TOOLKIT_SIF)" ;; \
			bedtools)               sif="$(BEDTOOLS_SIF)" ;; \
			bowtie2)                sif="$(BOWTIE2_SIF)" ;; \
			deeptools)              sif="$(DEEPTOOLS_SIF)" ;; \
			diff_omics_r)           sif="$(DIFF_OMICS_R_SIF)" ;; \
			fithichip)              sif="$(FITHICHIP_SIF)" ;; \
			meme)                   sif="$(MEME_SIF)" ;; \
			meme_mpi)               sif="$(MEME_MPI_SIF)" ;; \
			peak_calling_toolkit)   sif="$(PEAK_CALLING_TOOLKIT_SIF)" ;; \
			qc_trim_toolkit)        sif="$(QC_TRIM_TOOLKIT_SIF)" ;; \
			rnaseq_toolkit)         sif="$(RNASEQ_TOOLKIT_SIF)" ;; \
			scriptmanager_samtools) sif="$(SCRIPTMANAGER_SAMTOOLS_SIF)" ;; \
			ucsc_kent_toolkit)      sif="$(UCSC_KENT_TOOLKIT_SIF)" ;; \
		esac; \
		if [ -f "$(SIF_DIR)/$$sif" ]; then \
			echo "=== Functional testing $(SIF_DIR)/$$sif ==="; \
			CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash "tests/test_$${target}.sh" "$(SIF_DIR)/$$sif"; \
		fi; \
	done

test-all:
	@set -e; \
	for s in $(ALL_SIFS); do \
		if [ -f "$(SIF_DIR)/$$s" ]; then \
			echo "=== Testing $(SIF_DIR)/$$s ==="; \
			$(CONTAINER_ENGINE) test "$(SIF_DIR)/$$s"; \
		fi; \
	done

manifests:
	@set -e; \
	for s in $(ALL_SIFS); do \
		if [ -f "$(SIF_DIR)/$$s" ]; then \
			CONTAINER_ENGINE=$(CONTAINER_ENGINE) bash scripts/export_manifest.sh "$(SIF_DIR)/$$s" "$(MANIFEST_DIR)"; \
		fi; \
	done

clean:
	@for s in $(ALL_SIFS); do \
		rm -f "$(SIF_DIR)/$$s"; \
	done
