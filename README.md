<p align="center">
  <img src="assets/egc-containers-banner.jpg" alt="EGC-containers — Version-pinned container recipes for functional genomics" width="100%">
</p>

<p align="center">
  <a href="https://github.com/EpiGenomicsCode/EGC-containers/actions/workflows/ci-pilot.yml">
    <img src="https://github.com/EpiGenomicsCode/EGC-containers/actions/workflows/ci-pilot.yml/badge.svg" alt="CI Pilot">
  </a>
  <a href="https://github.com/orgs/EpiGenomicsCode/packages?repo_name=EGC-containers">
    <img src="https://img.shields.io/badge/GHCR-oras%3A%2F%2Fghcr.io-0d5c63?logo=github" alt="GHCR Registry">
  </a>
  <a href="https://apptainer.org/">
    <img src="https://img.shields.io/badge/Apptainer_%2F_Singularity-%E2%89%A51.1_%2F_%E2%89%A53.6-1d7088" alt="Apptainer / Singularity">
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-e0a96d.svg" alt="License: MIT">
  </a>
</p>

<p align="center">
  <strong>Version-pinned Apptainer / Singularity container definitions for reproducible epigenomics and functional genomics workflows.</strong><br>
  Maintained by the <a href="https://github.com/EpiGenomicsCode">EpiGenomicsCode (EGC)</a> community.
</p>

<p align="center">
  <a href="#container-catalog">Container Catalog</a> &middot;
  <a href="#quick-start">Quick Start</a> &middot;
  <a href="#hpc-execution-ub-ccr--slurm">HPC / UB CCR Guide</a> &middot;
  <a href="#validation--ci">Validation &amp; CI</a> &middot;
  <a href="CONTRIBUTING.md">Contributing</a> &middot;
  <a href="#citation--license">Citation</a>
</p>

---

## Overview & Design Principles

`EGC-containers` provides curated, reproducible container recipes supporting high-resolution functional genomics assays — including **ChIP-exo, ChIP-seq, ATAC-seq, MNase-seq, PRO-cap, RNA-seq, HiChIP / 3D chromatin**, and **de novo motif discovery**.

This repository serves:
- **Wet- and dry-lab researchers** running epigenomics and transcriptomics workflows on university HPC clusters (such as **University at Buffalo CCR `ub-hpc`**) and high-throughput computing grids (**OSG / HTCondor**).
- **Pipeline developers** integrating immutable, version-locked containers into Slurm job arrays, Nextflow, or Snakemake.
- **Collaborators and reviewers** reproducing published EGC analyses with exact, auditable software stacks.

### Why `EGC-containers`?
- **Co-executed workflow bundles:** Stock [BioContainers](https://biocontainers.pro/) package one tool per image, forcing tightly coupled pipes (`bwa mem | samtools sort` + `picard MarkDuplicates`, or `STAR` + `samtools` + `featureCounts`) across multiple containers and multiple `.sif` transfers per HTC job. EGC bundles (`aligner_toolkit`, `rnaseq_toolkit`, `scriptmanager_samtools`) consolidate multi-step stages into a single self-contained `.sif`.
- **Custom compiled & multi-language stacks:** Core EGC workflows — including **OpenMPI-enabled parallel MEME Suite** (`meme_5.5.8_mpi.def`), **FitHiChIP + HiC-Pro + Python + R/Bioconductor** (`fithichip_11.0.def`), and **ScriptManager + samtools/htslib** (`scriptmanager_samtools_1.3.def`) — are unavailable or incomplete in stock Bioconda builds.
- **Self-documenting version provenance:** Every `.def` and `.sif` filename embeds its upstream tool version (for single-algorithm containers) or toolkit version (for multi-tool bundles), so job scripts and logs always record exact software versions without requiring users to inspect metadata.
- **HPC filesystem & environment hygiene:** A single immutable `.sif` avoids creating tens of thousands of small Conda files on shared parallel filesystems (GPFS/Lustre) and isolates runs from host `~/.local` Python packages, `LD_LIBRARY_PATH` modules, Perl `PERL5LIB`, and user `~/.Rprofile` / `~/R` libraries.

> **Tip:** For standalone Bioconda tools not listed below, you can pull an official pre-built BioContainer directly via `apptainer pull docker://quay.io/biocontainers/<tool>:<tag>`.

---

## Container Catalog

| Container | Definition File(s) | Output `.sif` | Pinned Software Stack | Primary Workflows |
| --- | --- | --- | --- | --- |
| [`aligner_toolkit`](aligner_toolkit/) | [`aligner_toolkit_1.1.def`](aligner_toolkit/aligner_toolkit_1.1.def) | `aligner_toolkit_1.1.sif` | `bowtie2` 2.5.4, `bwa` 0.7.18, `minimap2` 2.28, `STAR` 2.7.11b, `samtools` 1.21, `picard` 3.1.1 | Short- and long-read alignment, BAM sorting/indexing, duplicate marking |
| [`bedtools`](bedtools/) | [`bedtools_2.31.1.def`](bedtools/bedtools_2.31.1.def) | `bedtools_2.31.1.sif` | `bedtools` 2.31.1 *(GHCR + micromamba CI pilot)* | Genomic interval arithmetic, intersections, merging, coverage |
| [`bowtie2`](bowtie2/) | [`bowtie2_2.5.4.def`](bowtie2/bowtie2_2.5.4.def) | `bowtie2_2.5.4.sif` | `bowtie2` 2.5.4 | Short-read genome alignment and index building |
| [`deeptools`](deeptools/) | [`deeptools_3.5.6.def`](deeptools/deeptools_3.5.6.def) | `deeptools_3.5.6.sif` | `deepTools` 3.5.6 | BAM-to-bigWig tracks (ATAC-seq, ChIP-seq, ChIP-exo, PRO-cap, MNase-seq), heatmaps, profiles |
| [`fithichip`](fithichip/) | [`fithichip_11.0.def`](fithichip/fithichip_11.0.def) | `fithichip_11.0.sif` | `FitHiChIP` 11.0, `HiC-Pro` 3.1.0, `python` 3.11 (+ `bowtie2`, `samtools`, `bedtools`, `macs2`, `cooler`, `hic-straw`, `iced`, R `GenomicRanges`/`edgeR`) | HiChIP chromatin loop calling and differential loop analysis |
| [`meme`](meme/) | [`meme_5.5.8.def`](meme/meme_5.5.8.def), [`meme_5.5.8_mpi.def`](meme/meme_5.5.8_mpi.def) | `meme_5.5.8.sif`, `meme_5.5.8_mpi.sif` | `MEME Suite` 5.5.8 (Bioconda build & OpenMPI source build for multi-core `meme -p`) | De novo motif discovery and scanning (`meme`, `meme-chip`, `fimo`, `tomtom`) |
| [`rnaseq_toolkit`](rnaseq_toolkit/) | [`rnaseq_toolkit_1.0.def`](rnaseq_toolkit/rnaseq_toolkit_1.0.def) | `rnaseq_toolkit_1.0.sif` | `STAR` 2.7.11b, `salmon` 1.10.3, `kallisto` 0.51.1, `samtools` 1.21, `HTSeq` 2.0.9, `subread` (`featureCounts`) 2.1.1 | Splice-aware RNA-seq alignment, read counting, alignment-free quantification |
| [`scriptmanager_samtools`](scriptmanager_samtools/) | [`scriptmanager_samtools_1.3.def`](scriptmanager_samtools/scriptmanager_samtools_1.3.def) | `scriptmanager_samtools_1.3.sif` | `ScriptManager` 0.15, `samtools` 1.21, `htslib` (`bgzip`, `tabix`) 1.21 | Epigenomics coordinate/BAM/figure processing and HTCondor/OSG workflows |

---

## Quick Start

> **Runtime:** Requires **Apptainer ≥ 1.1** (recommended) or **Singularity CE ≥ 3.6**. CLI subcommands (`pull`, `build`, `test`, `exec`, `run`, `inspect`) are interchangeable between `apptainer` and `singularity`.

### 1. Pull Pre-Built Containers from GHCR
CI-verified `.sif` images are published to **GitHub Container Registry (`ghcr.io`)** via Apptainer's native `oras://` protocol (currently live for the `bedtools:2.31.1` pilot, with remaining containers rolling out next):

```bash
apptainer pull bedtools_2.31.1.sif oras://ghcr.io/epigenomicscode/egc-containers/bedtools:2.31.1
apptainer test bedtools_2.31.1.sif
```

### 2. Build from Definition Files (`.def`)
```bash
# List all versioned build targets
make list

# Build a single container (outputs ./bedtools_2.31.1.sif)
make bedtools

# Build into a shared directory or with --fakeroot
make aligner_toolkit SIF_DIR=/path/to/sifs BUILD_FLAGS=--fakeroot

# Or invoke apptainer directly
apptainer build bedtools_2.31.1.sif bedtools/bedtools_2.31.1.def
```

### 3. Run & Inspect Containers
```bash
# Inspect OCI metadata labels and built-in help
apptainer inspect --labels bedtools_2.31.1.sif
apptainer run-help aligner_toolkit_1.1.sif

# Execute a single command
apptainer exec aligner_toolkit_1.1.sif samtools --version

# Run a multi-step pipeline inside one container invocation
apptainer exec aligner_toolkit_1.1.sif bash -c '
  bwa mem -t 8 ref.fa R1.fastq.gz R2.fastq.gz | samtools sort -@ 4 -o sorted.bam -
  samtools index sorted.bam
'
```

---

## HPC Execution (UB CCR & Slurm)

Ready-to-submit Slurm templates tailored to the **University at Buffalo Center for Computational Research (`ub-hpc`)** live in [`examples/ub_ccr/`](examples/ub_ccr/). Key cluster practices:

- **Pull to shared project storage:** Keep versioned `.sif` images under `/projects/academic/<your_group>/containers/` rather than your 25 GB `/user/<username>` home directory.
- **Redirect cache & temp paths:** Set `APPTAINER_CACHEDIR="${SLURMTMPDIR}"` and `APPTAINER_TMPDIR="${SLURMTMPDIR}"` so pulls and heavy jobs (`STAR --outTmpDir`, `picard TMP_DIR`, `samtools sort -T`) use fast node-local `/scratch/$SLURM_JOB_ID` instead of home quotas, compute-node `/tmp`, or decommissioned `/vscratch`.
- **Bind automounted paths explicitly:** Pass `-B "/projects/academic/${GROUP},${SLURMTMPDIR}"` (or export `APPTAINER_BINDPATH`).
- **Host isolation built in:** Every recipe sets `PYTHONNOUSERSITE=1` and clears inherited `PYTHONPATH`, `LD_LIBRARY_PATH`, `PERL5LIB`/`PERL_LOCAL_LIB_ROOT` (plus host R profiles/libraries in `fithichip`). Pass `--cleanenv` (`-e`) when strict host environment scrubbing is needed.

---

## Repository Layout

```text
EGC-containers/
├── aligner_toolkit/          # Multi-aligner + samtools + Picard recipe & README
├── bedtools/                 # Minimal bedtools recipe (micromamba + GHCR pilot) & README
├── bowtie2/                  # Standalone Bowtie2 recipe & README
├── deeptools/                # deepTools signal-track & plotting recipe & README
├── fithichip/                # FitHiChIP + HiC-Pro + R/Bioconductor recipe & README
├── meme/                     # MEME Suite (Bioconda + OpenMPI source) recipes & README
├── rnaseq_toolkit/           # RNA-seq alignment & quantification recipe & README
├── scriptmanager_samtools/   # ScriptManager + samtools/htslib recipe & README
├── assets/                   # Repository visual assets
├── examples/ub_ccr/          # UB CCR (ub-hpc) Slurm batch templates & cluster guide
├── scripts/                  # Static definition & metadata validator (validate_defs.py)
├── tests/                    # Synthetic toy genomics fixtures & functional test scripts
├── .github/                  # CI workflows, Issue forms, and PR template
├── Makefile                  # Standardized lint, build, and test targets
├── CONTRIBUTING.md           # Naming conventions, .def standards, and PR checklist
├── CITATION.cff              # Machine-readable citation metadata (BibTeX / APA)
└── LICENSE                   # MIT License
```

---

## Validation & CI

- **Static linting & syntax validation** (runs locally on macOS or Linux in `<1s`):
  ```bash
  make lint
  ```
  Validates lowercase version-embedded naming, required sections and OCI `%labels`, POSIX `/bin/sh -n` and `/bin/bash -n` syntax across every `.def` scriptlet, and stale-reference checks across all READMEs and Slurm templates.
- **Automated build, functional tests & GHCR publishing:** [`.github/workflows/ci-pilot.yml`](.github/workflows/ci-pilot.yml) builds `.sif` images on `ubuntu-latest`, executes `%test` and synthetic toy-data functional tests ([`tests/`](tests/)) as an unprivileged user, pushes verified images to `oras://ghcr.io/epigenomicscode/egc-containers/...`, and round-trip verifies the published SHA256 digest.

---

## Contributing

Contributions, bug reports, and new container requests are welcome!
- Read [`CONTRIBUTING.md`](CONTRIBUTING.md) for naming conventions, `.def` standards, and the PR checklist.
- Open a [Bug Report](https://github.com/EpiGenomicsCode/EGC-containers/issues/new?template=bug_report.yml) or [Container / Tool Request](https://github.com/EpiGenomicsCode/EGC-containers/issues/new?template=container_request.yml) on GitHub Issues.

---

## Citation & License

If you use `EGC-containers` in published research, please cite this repository using the **Cite this repository** button in the GitHub sidebar (powered by [`CITATION.cff`](CITATION.cff)) as well as the underlying bioinformatics tools packaged within each container.

Distributed under the [MIT License](LICENSE).
