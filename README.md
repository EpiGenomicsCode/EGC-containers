<p align="center">
  <img src="assets/egc-containers-banner.jpg" alt="EGC-containers — Version-pinned container recipes for functional genomics" width="100%">
</p>

<p align="center">
  <a href="https://github.com/EpiGenomicsCode/EGC-containers/actions/workflows/ci.yml">
    <img src="https://github.com/EpiGenomicsCode/EGC-containers/actions/workflows/ci.yml/badge.svg" alt="CI Build, Test & Publish">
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
  <a href="#which-container-do-i-need">Assay Guide</a> &middot;
  <a href="#container-catalog">Container Catalog</a> &middot;
  <a href="#quick-start">Quick Start</a> &middot;
  <a href="#hpc-execution-ub-ccr-osg--slurm">HPC / UB CCR</a> &middot;
  <a href="#workflow-managers-nextflow--snakemake">Workflows</a> &middot;
  <a href="#validation--ci">Validation &amp; CI</a> &middot;
  <a href="CONTRIBUTING.md">Contributing</a> &middot;
  <a href="#citation--license">Citation</a>
</p>

---

## Which Container Do I Need?

Starting with raw FASTQ files? Use [`qc_trim_toolkit`](qc_trim_toolkit/) for quality checks and adapter trimming as needed. If you already have aligned reads or selected regions, skip to the step you need.

| Assay or goal | Container workflow | What you get |
| --- | --- | --- |
| **ChIP-exo / PRO-cap** | [`aligner_toolkit`](aligner_toolkit/) → [`peak_calling_toolkit`](peak_calling_toolkit/) (`EGC-genetrack`, `EGC-chexmix`) → [`deeptools`](deeptools/#usage-examples) | Base-pair binding events, motif subtypes & stranded 5′ signal tracks |
| **ChIP-seq / ATAC-seq / MNase-seq** | [`aligner_toolkit`](aligner_toolkit/) → [`peak_calling_toolkit`](peak_calling_toolkit/) (`MACS3`, `MACS2`, `Genrich`, `HOMER`, `MultiGPS`) → [`deeptools`](deeptools/#usage-examples) | Narrow/broad peak calls, coverage tracks, heatmaps and profiles |
| **CUT&RUN / CUT&Tag & broad histones** | [`aligner_toolkit`](aligner_toolkit/) → [`peak_calling_toolkit`](peak_calling_toolkit/) (`SEACR`, `GoPeaks`, `epic2`) → [`diff_omics_r`](diff_omics_r/) | Sparse-background peaks, broad histone domains & differential binding |
| **RNA-seq** | [`rnaseq_toolkit`](rnaseq_toolkit/) → [`diff_omics_r`](diff_omics_r/) (or [`deeptools`](deeptools/) for genomic BAM coverage tracks) | Gene counts, transcript abundance, differential expression & enrichment |
| **HiChIP** | [`fithichip`](fithichip/) (HiC-Pro → FitHiChIP) | Valid read pairs and chromatin loop calls |
| **Motif discovery** | [`bedtools`](bedtools/) (extract FASTA) → [`meme`](meme/) or [`meme_mpi`](meme/) for parallel runs | Motifs in peak or promoter sequences |
| **Differential binding & annotation** | [`diff_omics_r`](diff_omics_r/) (`DiffBind`, `csaw`, `ChIPseeker`) | Differential chromatin regions, peak-to-gene annotations & plots |

**Working with genomic intervals or browser tracks?** Use [`scriptmanager_samtools`](scriptmanager_samtools/) to expand windows around sites or compute ChIP-exo tag pileups, [`bedtools`](bedtools/) to intersect regions with annotations, and [`ucsc_kent_toolkit`](ucsc_kent_toolkit/) for bigWig/bigBed/bedGraph conversions and `liftOver`.

---

## Overview & Design Principles

`EGC-containers` provides curated, reproducible container recipes supporting high-resolution functional genomics assays — including **ChIP-exo, ChIP-seq, ATAC-seq, MNase-seq, PRO-cap, RNA-seq, HiChIP / 3D chromatin**, and **de novo motif discovery**.

This repository serves:
- **Wet- and dry-lab researchers** running epigenomics and transcriptomics workflows on university HPC clusters (such as **University at Buffalo CCR `ub-hpc`**) and high-throughput computing grids (**OSG / HTCondor**).
- **Pipeline developers** integrating immutable, version-locked containers into Slurm job arrays, Nextflow, or Snakemake.
- **Collaborators and reviewers** reproducing published EGC analyses with exact, auditable software stacks and embedded package manifests (`/opt/egc-manifest.txt`).

### Why `EGC-containers`?
- **Co-executed workflow bundles:** Stock [BioContainers](https://biocontainers.pro/) package one tool per image, forcing tightly coupled pipes (`bwa mem | samtools sort` + `picard MarkDuplicates`, `FastQC` + `fastp` + `MultiQC`, or `STAR` + `samtools` + `featureCounts`) across multiple containers and multiple `.sif` transfers per HTC job. EGC bundles (`qc_trim_toolkit`, `aligner_toolkit`, `rnaseq_toolkit`, `scriptmanager_samtools`) consolidate multi-step stages into a single self-contained `.sif`.
- **Custom compiled & multi-language stacks:** Core EGC workflows — including **OpenMPI-enabled parallel MEME Suite** (`meme_5.5.8_mpi.def`), **FitHiChIP + HiC-Pro + Python + R/Bioconductor** (`fithichip_11.0.def`), and **ScriptManager + samtools/htslib** (`scriptmanager_samtools_1.3.def`) — are unavailable or incomplete in stock Bioconda builds.
- **Compact, auditable images:** Every Conda-based recipe uses `mambaorg/micromamba:2.3.0-debian12-slim` (no Anaconda `defaults` channel), compiled recipes use 2-stage Apptainer builds to strip build toolchains from runtime images, and every `.sif` embeds a full build-time package manifest at `/opt/egc-manifest.txt`.
- **Self-documenting version provenance:** Every `.def` and `.sif` filename embeds its upstream tool version (for single-algorithm containers) or toolkit version (for multi-tool bundles), so job scripts and logs always record exact software versions without requiring users to inspect metadata.
- **HPC filesystem & environment hygiene:** A single immutable `.sif` avoids creating tens of thousands of small Conda files on shared parallel filesystems (GPFS/Lustre) and isolates runs from host `~/.local` Python packages, `LD_LIBRARY_PATH` modules, Perl `PERL5LIB`, and user `~/.Rprofile` / `~/R` libraries.

> **Tip:** For standalone Bioconda tools not listed below, you can pull an official pre-built BioContainer directly via `apptainer pull docker://quay.io/biocontainers/<tool>:<tag>`.

---

## Container Catalog

| Container | Definition File(s) | Output `.sif` | GHCR `oras://` Tag | Pinned Software Stack | Primary Workflows |
| --- | --- | --- | --- | --- | --- |
| [`aligner_toolkit`](aligner_toolkit/) | [`aligner_toolkit_1.1.def`](aligner_toolkit/aligner_toolkit_1.1.def) | `aligner_toolkit_1.1.sif` | `aligner_toolkit:1.1` | `bowtie2` 2.5.4, `bwa` 0.7.18, `minimap2` 2.28, `STAR` 2.7.11b, `samtools` 1.21, `htslib` 1.21, `picard` 3.1.1, `pigz` 2.8 | Short- and long-read alignment, BAM sorting/indexing, duplicate marking |
| [`bedtools`](bedtools/) | [`bedtools_2.31.1.def`](bedtools/bedtools_2.31.1.def) | `bedtools_2.31.1.sif` | `bedtools:2.31.1` | `bedtools` 2.31.1 | Genomic interval arithmetic, intersections, merging, coverage |
| [`bowtie2`](bowtie2/) | [`bowtie2_2.5.4.def`](bowtie2/bowtie2_2.5.4.def) | `bowtie2_2.5.4.sif` | `bowtie2:2.5.4` | `bowtie2` 2.5.4 | Short-read genome alignment and index building |
| [`deeptools`](deeptools/) | [`deeptools_3.5.6.def`](deeptools/deeptools_3.5.6.def) | `deeptools_3.5.6.sif` | `deeptools:3.5.6` | `deepTools` 3.5.6 (`python` 3.11) | BAM-to-bigWig tracks (ATAC-seq, ChIP-seq, ChIP-exo, PRO-cap, MNase-seq), heatmaps, profiles |
| [`diff_omics_r`](diff_omics_r/) | [`diff_omics_r_1.0.def`](diff_omics_r/diff_omics_r_1.0.def) | `diff_omics_r_1.0.sif` | `diff_omics_r:1.0` | `R` 4.3, `DESeq2` 1.42.0, `edgeR` 4.0.16, `limma` 3.58.1, `tximport` 1.30.0, `DiffBind` 3.12.0, `csaw` 1.36.0, `ChIPseeker` 1.38.0, `fgsea` 1.28.0, `clusterProfiler` 4.10.0 | Differential expression, differential chromatin binding, peak annotation & GSEA |
| [`fithichip`](fithichip/) | [`fithichip_11.0.def`](fithichip/fithichip_11.0.def) | `fithichip_11.0.sif` | `fithichip:11.0` | `FitHiChIP` 11.0, `HiC-Pro` 3.1.0, `python` 3.11, `R` 4.3 (+ `bowtie2`, `samtools`, `bedtools`, `macs2`, `cooler`, `hic-straw`, `iced`, `GenomicRanges`, `edgeR`) | HiChIP chromatin loop calling and differential loop analysis |
| [`meme`](meme/) | [`meme_5.5.8.def`](meme/meme_5.5.8.def), [`meme_5.5.8_mpi.def`](meme/meme_5.5.8_mpi.def) | `meme_5.5.8.sif`, `meme_5.5.8_mpi.sif` | `meme:5.5.8`, `meme_mpi:5.5.8` | `MEME Suite` 5.5.8 (micromamba build & 2-stage OpenMPI source build for multi-core `meme -p`) | De novo motif discovery and scanning (`meme`, `meme-chip`, `fimo`, `tomtom`) |
| [`peak_calling_toolkit`](peak_calling_toolkit/) | [`peak_calling_toolkit_1.0.def`](peak_calling_toolkit/peak_calling_toolkit_1.0.def) | `peak_calling_toolkit_1.0.sif` | `peak_calling_toolkit:1.0` | `EGC-genetrack` 3.0.0, `EGC-chexmix` 1.0, `MACS2` 2.2.9.1, `MACS3` 3.0.4, `Genrich` 0.6.2, `SEACR` 1.3, `GoPeaks` 1.0.0, `epic2` 0.0.54, `HOMER` 5.1, `MultiGPS` 0.74 (+ `MEME` 5.5.8, `samtools`, `bedtools`, `bedGraphToBigWig`) | ChIP-exo, ChIP-seq, ATAC-seq, CUT&RUN, CUT&Tag, MNase-seq & broad histone peak calling |
| [`qc_trim_toolkit`](qc_trim_toolkit/) | [`qc_trim_toolkit_1.0.def`](qc_trim_toolkit/qc_trim_toolkit_1.0.def) | `qc_trim_toolkit_1.0.sif` | `qc_trim_toolkit:1.0` | `FastQC` 0.12.1, `MultiQC` 1.27, `fastp` 0.24.0, `Cutadapt` 5.0, `Trim Galore` 0.6.10, `pigz` 2.8 | FASTQ quality control, adapter trimming, and MultiQC reporting |
| [`rnaseq_toolkit`](rnaseq_toolkit/) | [`rnaseq_toolkit_1.0.def`](rnaseq_toolkit/rnaseq_toolkit_1.0.def) | `rnaseq_toolkit_1.0.sif` | `rnaseq_toolkit:1.0` | `STAR` 2.7.11b, `salmon` 1.10.3, `kallisto` 0.51.1, `samtools` 1.21, `htslib` 1.21, `HTSeq` 2.0.9, `subread` (`featureCounts`) 2.1.1, `pigz` 2.8 | Splice-aware RNA-seq alignment, read counting, alignment-free quantification |
| [`scriptmanager_samtools`](scriptmanager_samtools/) | [`scriptmanager_samtools_1.3.def`](scriptmanager_samtools/scriptmanager_samtools_1.3.def) | `scriptmanager_samtools_1.3.sif` | `scriptmanager_samtools:1.3` | `ScriptManager` 0.15, `samtools` 1.21, `htslib` (`bgzip`, `tabix`) 1.21 | Epigenomics coordinate/BAM/figure processing and HTCondor/OSG workflows |
| [`ucsc_kent_toolkit`](ucsc_kent_toolkit/) | [`ucsc_kent_toolkit_1.0.def`](ucsc_kent_toolkit/ucsc_kent_toolkit_1.0.def) | `ucsc_kent_toolkit_1.0.sif` | `ucsc_kent_toolkit:1.0` | UCSC Kent utilities `v502` (`bedGraphToBigWig`, `bigWigToBedGraph`, `bedToBigBed`, `liftOver`, `faToTwoBit`, etc.), `pigz` 2.8, `curl` | BigWig/bigBed/bedGraph track conversion, coordinate `liftOver`, `.2bit` genome utilities |

All GHCR images are hosted under `oras://ghcr.io/epigenomicscode/egc-containers/<tag>` (see [`scripts/containers.json`](scripts/containers.json)).

---

## Quick Start

> **Runtime:** Requires **Apptainer ≥ 1.1** (recommended) or **Singularity CE ≥ 3.6** on **Linux `x86_64` (`linux/amd64`)**. CLI subcommands (`pull`, `build`, `test`, `exec`, `run`, `inspect`) are interchangeable between `apptainer` and `singularity`.

### 1. Pull Pre-Built Containers from GHCR
CI-verified `.sif` images for all 13 containers are published to **GitHub Container Registry (`ghcr.io`)** via Apptainer's native `oras://` protocol (no `root` or local build required):

```bash
# Alignment, QC, Peak Calling & RNA-seq toolkits
apptainer pull qc_trim_toolkit_1.0.sif        oras://ghcr.io/epigenomicscode/egc-containers/qc_trim_toolkit:1.0
apptainer pull aligner_toolkit_1.1.sif        oras://ghcr.io/epigenomicscode/egc-containers/aligner_toolkit:1.1
apptainer pull peak_calling_toolkit_1.0.sif   oras://ghcr.io/epigenomicscode/egc-containers/peak_calling_toolkit:1.0
apptainer pull rnaseq_toolkit_1.0.sif         oras://ghcr.io/epigenomicscode/egc-containers/rnaseq_toolkit:1.0
apptainer pull diff_omics_r_1.0.sif           oras://ghcr.io/epigenomicscode/egc-containers/diff_omics_r:1.0

# Standalone & epigenomics signal/coordinate/track containers
apptainer pull bedtools_2.31.1.sif            oras://ghcr.io/epigenomicscode/egc-containers/bedtools:2.31.1
apptainer pull bowtie2_2.5.4.sif              oras://ghcr.io/epigenomicscode/egc-containers/bowtie2:2.5.4
apptainer pull deeptools_3.5.6.sif            oras://ghcr.io/epigenomicscode/egc-containers/deeptools:3.5.6
apptainer pull scriptmanager_samtools_1.3.sif oras://ghcr.io/epigenomicscode/egc-containers/scriptmanager_samtools:1.3
apptainer pull ucsc_kent_toolkit_1.0.sif      oras://ghcr.io/epigenomicscode/egc-containers/ucsc_kent_toolkit:1.0

# Motif discovery & 3D chromatin (HiChIP)
apptainer pull meme_5.5.8.sif                 oras://ghcr.io/epigenomicscode/egc-containers/meme:5.5.8
apptainer pull meme_5.5.8_mpi.sif             oras://ghcr.io/epigenomicscode/egc-containers/meme_mpi:5.5.8
apptainer pull fithichip_11.0.sif             oras://ghcr.io/epigenomicscode/egc-containers/fithichip:11.0
```

**Bulk pulls & Makefile shortcuts** (no `root` required):
```bash
# Pull all 13 containers directly on any HPC cluster WITHOUT cloning this repo
curl -fsSL https://raw.githubusercontent.com/EpiGenomicsCode/EGC-containers/main/examples/ub_ccr/pull_all_containers.sh \
  | bash -s -- /path/to/containers

# Or, from a cloned repo, pull one or all containers via Makefile
make pull-qc_trim_toolkit SIF_DIR=/path/to/containers
make pull-all SIF_DIR=/path/to/containers

# Verify any downloaded image
apptainer test /path/to/containers/bedtools_2.31.1.sif
```

> **Immutable commit-pinned tags for publications:** Every CI build publishes both the version tag (`<target>:<version>`) and an immutable commit-pinned tag (`<target>:<version>-<7-char-git-sha>`, e.g. `bedtools:2.31.1-1acd7e2`). Use the commit-pinned tag (listed alongside the `.sif` SHA256 digest in each CI run summary) when locking exact builds for manuscripts.

### 2. Build from Definition Files (`.def`)
```bash
# List all 13 versioned build targets
make list

# Build a single container (outputs ./qc_trim_toolkit_1.0.sif)
make qc_trim_toolkit

# Build into a shared directory or with --fakeroot
make aligner_toolkit SIF_DIR=/path/to/sifs BUILD_FLAGS=--fakeroot

# Or invoke apptainer directly
apptainer build bedtools_2.31.1.sif bedtools/bedtools_2.31.1.def
```

### 3. Run, Test & Inspect Manifests
```bash
# Inspect OCI metadata labels, built-in help, and full package manifest
apptainer inspect --labels qc_trim_toolkit_1.0.sif
apptainer run-help qc_trim_toolkit_1.0.sif
apptainer exec qc_trim_toolkit_1.0.sif cat /opt/egc-manifest.txt

# Export formatted manifests for all built .sif files into manifests/
make manifests

# Execute a multi-step pipeline inside one container invocation
apptainer exec aligner_toolkit_1.1.sif bash -c '
  bwa mem -t 8 ref.fa R1.fastq.gz R2.fastq.gz | samtools sort -@ 4 -o sorted.bam -
  samtools index sorted.bam
'
```

---

## HPC Execution (UB CCR, OSG & Slurm)

Ready-to-submit cluster templates live under [`examples/`](examples/):
- **University at Buffalo CCR (`ub-hpc`, Slurm):** [`examples/ub_ccr/`](examples/ub_ccr/) — 9 Slurm batch templates (`qc_trim_reads`, `align_and_dedup`, `peak_calling_chipexo_chipseq`, `deeptools_chipexo_bigwig`, `scriptmanager_chipexo_pileup`, `meme_mpi_parallel`, `rnaseq_star_quant`, `diff_omics_deseq2`, `fithichip_loops`) plus [`pull_all_containers.sh`](examples/ub_ccr/pull_all_containers.sh).
- **OSG / HTCondor (`OSPool`):** [`examples/osg_htcondor/`](examples/osg_htcondor/) — container-universe HTCondor submit template and worker script for high-throughput `scriptmanager_samtools_1.3.sif` fan-out.

Key cluster practices:
- **Pull to shared project storage:** Keep versioned `.sif` images under `/projects/academic/<your_group>/containers/` rather than your 25 GB `/user/<username>` home directory.
- **Redirect cache & temp paths:** Set `APPTAINER_CACHEDIR="${SLURMTMPDIR}"` and `APPTAINER_TMPDIR="${SLURMTMPDIR}"` so pulls and heavy jobs (`STAR --outTmpDir`, `picard TMP_DIR`, `samtools sort -T`) use fast node-local `/scratch/$SLURM_JOB_ID` instead of home quotas, compute-node `/tmp`, or decommissioned `/vscratch`.
- **Bind automounted paths explicitly:** Pass `-B "/projects/academic/${GROUP},${SLURMTMPDIR}"` (or export `APPTAINER_BINDPATH`).
- **Host isolation built in:** Every recipe sets `PYTHONNOUSERSITE=1` and clears inherited `PYTHONPATH`, `LD_LIBRARY_PATH`, `PERL5LIB`/`PERL_LOCAL_LIB_ROOT` (plus host R profiles/libraries in `fithichip`). Pass `--cleanenv` (`-e`) when strict host environment scrubbing is needed.

### HPC Troubleshooting & FAQ

| Symptom | Cause | Fix |
| --- | --- | --- |
| `Disk quota exceeded` during `apptainer pull` | Apptainer defaults its pull cache to `~/.apptainer/cache` in `$HOME` (25 GB quota on UB CCR) | Export `APPTAINER_CACHEDIR="${SLURMTMPDIR:-/tmp/$USER/apptainer_cache}"` and `APPTAINER_TMPDIR` before pulling (especially for `fithichip_11.0.sif`) |
| `FATAL: Image file already exists` | `apptainer pull` refuses to overwrite an existing `.sif` by default | Pass `--force` (`apptainer pull --force ...`, `make pull-<target> PULL_FLAGS=--force`, or `pull_all_containers.sh --force`) |
| `No such file or directory` on valid host files/symlinks | Target directory or physical symlink target is outside Apptainer's default bind mounts | Explicitly bind both your project directory and any symlinked reference root (`--bind /projects/academic/${GROUP},/shared/genomes,${SLURMTMPDIR}`) |
| `UNAUTHORIZED: authentication required` on GHCR | Expired or differently scoped token cached locally in `~/.apptainer/remote.yaml` or `~/.docker/config.json` | Clear stale credentials with `apptainer registry logout oras://ghcr.io` — all published EGC containers allow anonymous pulls |

---

## Workflow Managers (Nextflow & Snakemake)

Both **Nextflow** and **Snakemake** natively pull `oras://ghcr.io/epigenomicscode/egc-containers/<target>:<tag>` URIs — see [`examples/workflows/`](examples/workflows/) for complete drop-in templates:

```bash
# Nextflow: attach examples/workflows/nextflow.config and share one Apptainer cache dir
export NXF_APPTAINER_CACHEDIR="/projects/academic/<your_group>/containers/nxf_cache"
nextflow run main.nf -c examples/workflows/nextflow.config

# Snakemake (>= 8): run examples/workflows/Snakefile with Apptainer deployment
snakemake -s examples/workflows/Snakefile --cores 8 \
  --software-deployment-method apptainer \
  --apptainer-prefix "/projects/academic/<your_group>/containers/snakemake_cache" \
  --apptainer-args "--bind /projects/academic/<your_group>"
```

---

## Repository Layout

```text
EGC-containers/
├── aligner_toolkit/          # Multi-aligner + samtools/htslib + Picard + pigz recipe & README
├── bedtools/                 # Minimal bedtools recipe & README
├── bowtie2/                  # Standalone Bowtie2 recipe & README
├── deeptools/                # deepTools signal-track & plotting recipe & README
├── diff_omics_r/             # R 4.3 + Bioconductor (DESeq2, edgeR, DiffBind, csaw, ChIPseeker) recipe & README
├── fithichip/                # 2-stage FitHiChIP + HiC-Pro + R/Bioconductor recipe & README
├── meme/                     # MEME Suite (micromamba + 2-stage OpenMPI source) recipes & README
├── peak_calling_toolkit/     # 2-stage 10-caller epigenomics peak-calling toolkit recipe & README
├── qc_trim_toolkit/          # FastQC + MultiQC + fastp + Cutadapt + Trim Galore + pigz recipe & README
├── rnaseq_toolkit/           # RNA-seq alignment & quantification recipe & README
├── scriptmanager_samtools/   # 2-stage ScriptManager + samtools/htslib recipe & README
├── ucsc_kent_toolkit/        # UCSC Kent utilities (v502: bigWig, bigBed, liftOver, 2bit) recipe & README
├── assets/                   # Repository visual assets
├── examples/
│   ├── ub_ccr/               # UB CCR (ub-hpc) Slurm batch templates & bulk GHCR pull script
│   ├── osg_htcondor/         # OSG / HTCondor container-universe submit & worker templates
│   └── workflows/            # Drop-in Nextflow (nextflow.config) & Snakemake (Snakefile) templates
├── manifests/                # Documentation & local export directory for container package manifests
├── scripts/                  # Validator (validate_defs.py), catalog (containers.json), manifest exporter
├── tests/                    # Synthetic toy genomics fixtures & 13 functional test scripts
├── .github/                  # CI matrix workflow (ci.yml), Issue forms, and PR template
├── Makefile                  # Standardized pull, lint, build, test, and manifest targets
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
  Validates lowercase version-embedded naming, required sections and OCI `%labels`, multi-stage POSIX `/bin/sh -n` and `/bin/bash -n` syntax across every `.def` scriptlet, embedded `/opt/egc-manifest.txt`, `scripts/containers.json` catalog consistency, and stale-reference checks across all READMEs and example templates.
- **Automated incremental build, functional tests, manifests & GHCR publishing:** [`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs `make lint` on every push/PR (~5 s) and uses [`scripts/select_ci_matrix.py`](scripts/select_ci_matrix.py) to compute an incremental per-package matrix so pushes and PRs build, test, and publish **only** the individual container package(s) whose `.def` recipe, build assets, catalog entry, or test script changed (doc, example, Makefile, and workflow edits trigger 0 container rebuilds; manual `workflow_dispatch` supports targeted single-package or `all` rebuilds). Each selected container executes `%test` and synthetic toy-data functional tests ([`tests/`](tests/)) as an unprivileged user, exports its package manifest (90-day artifacts + job summaries — see [`manifests/README.md`](manifests/README.md)), pushes verified images to both `oras://ghcr.io/epigenomicscode/egc-containers/<target>:<version>` and the immutable `<version>-<git-sha>` tag, and round-trip verifies the published SHA256 digest.

---

## Contributing

Contributions, bug reports, and new container requests are welcome!
- Read [`CONTRIBUTING.md`](CONTRIBUTING.md) for naming conventions, `.def` standards, and the PR checklist.
- Open a [Bug Report](https://github.com/EpiGenomicsCode/EGC-containers/issues/new?template=bug_report.yml) or [Container / Tool Request](https://github.com/EpiGenomicsCode/EGC-containers/issues/new?template=container_request.yml) on GitHub Issues.

---

## Citation & License

If you use `EGC-containers` in published research, please cite this repository using the **Cite this repository** button in the GitHub sidebar (powered by [`CITATION.cff`](CITATION.cff)) as well as the underlying bioinformatics tools packaged within each container.

Distributed under the [MIT License](LICENSE).
