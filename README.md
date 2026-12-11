# EGC-containers

Curated **Apptainer / Singularity container definition files (`.def`)** for reproducible epigenomics and functional genomics workflows developed and maintained by the **EpiGenomicsCode (EGC)** community.

---

## Purpose & Who This Serves

`EGC-containers` provides portable, version-pinned container recipes supporting high-resolution functional genomics assays — including **ChIP-exo, ChIP-seq, ATAC-seq, MNase-seq, PRO-cap, RNA-seq, HiChIP / 3D chromatin**, and **de novo motif discovery**.

This repository serves:
- **Wet- and dry-lab researchers** running standard epigenomics and transcriptomics workflows on university HPC clusters (specifically **University at Buffalo CCR `ub-hpc`** and Slurm clusters) and high-throughput computing grids (**OSG / HTCondor**).
- **Pipeline developers** integrating reproducible containers into Slurm job arrays, Nextflow, or Snakemake workflows.
- **Collaborators and reviewers** reproducing published EGC analyses with exact, auditable software stacks.

### Why `EGC-containers` Instead of Raw Conda or Stock BioContainers?
- **Multi-tool workflow bundles without pipe overhead:** Stock [BioContainers](https://biocontainers.pro/) package one tool per image, forcing tightly coupled pipes (e.g., `bwa mem | samtools sort` followed by `picard MarkDuplicates`, or `STAR` + `samtools` + `featureCounts`) across multiple containers and multiple `.sif` transfers per HTC job. Toolkits such as `aligner_toolkit`, `rnaseq_toolkit`, and `scriptmanager_samtools` bundle co-executed stages into one self-contained `.sif`.
- **Custom compiled & multi-language stacks:** Several core EGC tools are unavailable or incomplete in stock Bioconda builds — including **OpenMPI-enabled parallel MEME Suite** (`meme_5.5.8_mpi.def`), **FitHiChIP + HiC-Pro + Python + R/Bioconductor** (`fithichip_11.0.def`), and **ScriptManager + samtools/htslib** (`scriptmanager_samtools_1.3.def`).
- **Self-documenting version provenance:** Every `.def` and built `.sif` filename embeds its upstream tool version (for single-algorithm containers) or toolkit version (for multi-tool bundles), so job scripts and logs always record exact software versions without relying on users to inspect image metadata.
- **Cluster filesystem & environment hygiene:** A single immutable `.sif` file avoids creating tens of thousands of small Conda files on shared parallel filesystems (GPFS/Lustre) and isolates runs from host `~/.local` Python packages, host `LD_LIBRARY_PATH` modules, Perl `PERL5LIB`, and user `~/.Rprofile` / `~/R` libraries.

> **Tip — Single-tool BioContainers:** If you need a single standard Bioconda tool that is not bundled here, you can also pull an official pre-built BioContainer directly via `apptainer pull docker://quay.io/biocontainers/<tool>:<tag>`.

---

## Container Catalog

| Container | Definition File(s) | Output `.sif` | Included Tools & Pinned Versions | Primary Use Cases |
| --- | --- | --- | --- | --- |
| [`aligner_toolkit`](aligner_toolkit/) | [`aligner_toolkit_1.1.def`](aligner_toolkit/aligner_toolkit_1.1.def) | `aligner_toolkit_1.1.sif` | `bowtie2` 2.5.4, `bwa` 0.7.18, `minimap2` 2.28, `STAR` 2.7.11b, `samtools` 1.21, `picard` 3.1.1 | Short- and long-read alignment, BAM sorting/indexing, duplicate marking |
| [`bedtools`](bedtools/) | [`bedtools_2.31.1.def`](bedtools/bedtools_2.31.1.def) | `bedtools_2.31.1.sif` | `bedtools` 2.31.1 *(micromamba minimal pilot)* | Genomic interval arithmetic, intersections, merging, and coverage |
| [`bowtie2`](bowtie2/) | [`bowtie2_2.5.4.def`](bowtie2/bowtie2_2.5.4.def) | `bowtie2_2.5.4.sif` | `bowtie2` 2.5.4 | Short-read genome alignment and index building |
| [`deeptools`](deeptools/) | [`deeptools_3.5.6.def`](deeptools/deeptools_3.5.6.def) | `deeptools_3.5.6.sif` | `deepTools` 3.5.6 | BAM-to-bigWig signal tracks (ATAC-seq, ChIP-seq, ChIP-exo, PRO-cap, MNase-seq), heatmaps, profile plots |
| [`fithichip`](fithichip/) | [`fithichip_11.0.def`](fithichip/fithichip_11.0.def) | `fithichip_11.0.sif` | `FitHiChIP` 11.0, `HiC-Pro` 3.1.0 (+ `bowtie2`, `samtools`, `bedtools`, `macs2`, `cooler`, `hic-straw`, `iced`, R `GenomicRanges`/`edgeR`) | HiChIP chromatin loop calling and differential loop analysis |
| [`meme`](meme/) | [`meme_5.5.8.def`](meme/meme_5.5.8.def), [`meme_5.5.8_mpi.def`](meme/meme_5.5.8_mpi.def) | `meme_5.5.8.sif`, `meme_5.5.8_mpi.sif` | `MEME Suite` 5.5.8 (Bioconda build & OpenMPI source build for multi-core `meme -p`) | De novo motif discovery and motif scanning (`meme`, `meme-chip`, `fimo`, `tomtom`) |
| [`rnaseq_toolkit`](rnaseq_toolkit/) | [`rnaseq_toolkit_1.0.def`](rnaseq_toolkit/rnaseq_toolkit_1.0.def) | `rnaseq_toolkit_1.0.sif` | `STAR` 2.7.11b, `salmon` 1.10.3, `kallisto` 0.51.1, `samtools` 1.21, `HTSeq` 2.0.9, `subread` (`featureCounts`) 2.1.1 | Splice-aware RNA-seq alignment, gene counting, and alignment-free quantification |
| [`scriptmanager_samtools`](scriptmanager_samtools/) | [`scriptmanager_samtools_1.3.def`](scriptmanager_samtools/scriptmanager_samtools_1.3.def) | `scriptmanager_samtools_1.3.sif` | `ScriptManager` 0.15, `samtools` 1.21, `htslib` (`bgzip`, `tabix`) 1.21 | Epigenomics coordinate/BAM/figure processing and HTCondor/OSG workflows |

---

## Repository Layout

```text
EGC-containers/
├── aligner_toolkit/          # Multi-aligner + samtools + Picard recipe & README
├── bedtools/                 # Minimal bedtools recipe (micromamba CI pilot) & README
├── bowtie2/                  # Standalone Bowtie2 recipe & README
├── deeptools/                # deepTools signal-track & plotting recipe & README
├── fithichip/                # FitHiChIP + HiC-Pro + R/Bioconductor recipe & README
├── meme/                     # MEME Suite (Bioconda + OpenMPI source) recipes & README
├── rnaseq_toolkit/           # RNA-seq alignment & quantification recipe & README
├── scriptmanager_samtools/   # ScriptManager + samtools/htslib recipe & README
├── examples/ub_ccr/          # UB CCR (ub-hpc) Slurm batch templates & cluster guide
├── scripts/                  # Recipe validation & lint utilities (validate_defs.py)
├── tests/                    # Synthetic toy genomics fixtures & functional test scripts
├── .github/workflows/        # Automated Apptainer CI build & toy-data test workflows
├── Makefile                  # Standardized build, lint, and test commands
├── CONTRIBUTING.md           # Naming conventions, .def standards, and PR checklist
└── LICENSE                   # MIT License
```

---

## Prerequisites & Building Containers

### Runtime Requirements
- **Apptainer ≥ 1.1** (recommended) or **Singularity CE ≥ 3.6**. CLI subcommands (`build`, `test`, `exec`, `run`, `shell`, `inspect`) are interchangeable between `apptainer` and `singularity`.

### Pulling Pre-Built Containers (GHCR)
CI-verified `.sif` images are published to **GitHub Container Registry (`ghcr.io`)** via Apptainer's native `oras://` protocol (currently live for the `bedtools:2.31.1` pilot, with remaining containers rolling out next):

```bash
# Pull a pre-built container directly (no root or local build required)
apptainer pull bedtools_2.31.1.sif oras://ghcr.io/epigenomicscode/egc-containers/bedtools:2.31.1
```

### Building with `make` or `apptainer build`
```bash
# List all available build targets
make list

# Build a single container (outputs ./bedtools_2.31.1.sif by default)
make bedtools

# Build into a custom directory (e.g., shared group storage) or with --fakeroot
make aligner_toolkit SIF_DIR=/path/to/sifs BUILD_FLAGS=--fakeroot

# Or invoke apptainer directly
apptainer build bedtools_2.31.1.sif bedtools/bedtools_2.31.1.def
```

> **Note on Building on HPC Clusters (including UB CCR):** Building `.def` recipes that run `apt-get` or create multi-UID files typically requires `root` (or full user-namespace `--fakeroot`, which is restricted on many HPC login and compute nodes). On UB CCR, build `.sif` images via GitHub Actions or on a local Linux machine with `sudo`, then copy the verified versioned `.sif` image directly to `/projects/academic/<your_group>/containers/`.

---

## Running, Inspecting & Testing Containers

```bash
# Run built-in container smoke tests (%test)
apptainer test bedtools_2.31.1.sif

# Inspect container metadata labels and built-in help
apptainer inspect --labels bedtools_2.31.1.sif
apptainer run-help aligner_toolkit_1.1.sif

# Execute a specific command inside a container
apptainer exec aligner_toolkit_1.1.sif samtools --version

# Run a multi-step pipeline inside a single container invocation
apptainer exec aligner_toolkit_1.1.sif bash -c '
  bwa mem -t 8 ref.fa R1.fastq.gz R2.fastq.gz | samtools sort -@ 4 -o sorted.bam -
  samtools index sorted.bam
'
```

### HPC Best Practices (UB CCR & General Slurm)
See [`examples/ub_ccr/`](examples/ub_ccr/) for complete **University at Buffalo CCR (`ub-hpc`)** Slurm batch templates and guidance. Key rules when running on HPC:
- **Bind shared storage explicitly:** Pass `-B /projects/academic/<your_group>,$SLURMTMPDIR` (or export `APPTAINER_BINDPATH`) so automounted project paths and node-local scratch are visible inside the container.
- **Protect `$HOME` quotas:** Redirect `APPTAINER_CACHEDIR="$SLURMTMPDIR"` and `APPTAINER_TMPDIR="$SLURMTMPDIR"` before pulling or running jobs (CCR `/user/<username>` home directories have a 25 GB quota).
- **Use `$SLURMTMPDIR` for heavy temp files:** Point `STAR --outTmpDir`, `picard TMP_DIR`, and `samtools sort -T` to `$SLURMTMPDIR` instead of compute-node `/tmp` (note that CCR's legacy `/vscratch` filesystem has been decommissioned).
- **Built-in host environment isolation:** Every `.def` sets `PYTHONNOUSERSITE=1` and clears inherited `PYTHONPATH`, `LD_LIBRARY_PATH`, `PERL5LIB`/`PERL_LOCAL_LIB_ROOT` (and host R profiles/libraries in `fithichip`). Pass `--cleanenv` (`-e`) for strict host environment scrubbing when needed.

---

## Validation & Automated Testing

- **Static linting & syntax check** (runs locally on macOS or Linux in <1s):
  ```bash
  make lint
  # equivalent to: python3 scripts/validate_defs.py
  ```
- **Functional toy-data tests (`tests/`):** Verified on Linux runners in GitHub Actions (`.github/workflows/ci-pilot.yml`, currently piloted on `bedtools` before rolling out across all 9 recipes) using tiny synthetic fixtures in [`tests/data/`](tests/data/).

---

## Contributing, Support & License

- **Contributing:** Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) for directory/file naming rules (`lowercase_snake_case`), `.def` standards (`micromamba`, multi-stage builds, `%environment` isolation, `set -e` `%test`), and the PR checklist.
- **Issues & Tool Requests:** Open an issue on [GitHub Issues](https://github.com/EpiGenomicsCode/EGC-containers/issues) to report a build/runtime problem or request a new tool version or toolkit.
- **License:** Distributed under the [MIT License](LICENSE).
