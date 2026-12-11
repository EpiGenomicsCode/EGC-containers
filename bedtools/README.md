# bedtools 2.31.1 Singularity Container

This directory contains an Apptainer/Singularity definition file for building a minimal portable container with [bedtools](https://bedtools.readthedocs.io/en/latest/) **v2.31.1**, installed via `micromamba` (`conda-forge` + `bioconda`) on `mambaorg/micromamba:2.3.0-debian12-slim`.  
The container includes all bedtools command-line subcommands (e.g., `bedtools intersect`, `bedtools closest`, `bedtools genomecov`) in the system `PATH`.

---

## Notes
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (strict `conda-forge` + `bioconda` channels; no Anaconda `defaults`)
- **Pinned version:** bedtools v2.31.1
- **Location:** bedtools binaries installed in `/opt/conda/bin`

---

## Pulling the Pre-Built Container (GHCR)

Download the pre-built, CI-tested `.sif` directly from GitHub Container Registry without needing `root` or building locally:
```bash
apptainer pull bedtools_2.31.1.sif oras://ghcr.io/epigenomicscode/egc-containers/bedtools:2.31.1
```

---

## Building the Container

### Prerequisites
- Apptainer ≥ 1.1 **or** Singularity CE ≥ 3.6
- Internet access for downloading `mambaorg/micromamba` and Bioconda/conda-forge packages

### Build Command
```bash
apptainer build bedtools_2.31.1.sif bedtools_2.31.1.def
```

### Test Command
```bash
apptainer test bedtools_2.31.1.sif
```

### Run Command

Example command to check bedtools version
```bash
apptainer exec bedtools_2.31.1.sif bedtools --version
```

Example command to run `bedtools intersect`
```bash
apptainer exec bedtools_2.31.1.sif bedtools intersect -a peaks.bed -b regions.bed > overlap.bed
```

Example command via `%runscript`
```bash
apptainer run bedtools_2.31.1.sif merge -i peaks.bed > merged.bed
```
