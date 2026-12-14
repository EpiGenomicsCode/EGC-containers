# bedtools 2.31.1 Apptainer / Singularity Container

Minimal, portable container packaging [bedtools](https://bedtools.readthedocs.io/en/latest/) **v2.31.1** via `micromamba` (`conda-forge` + `bioconda`) with all `bedtools` command-line subcommands (`intersect`, `merge`, `closest`, `genomecov`, etc.) on `PATH`.

---

## Container Metadata

- **Definition file:** [`bedtools_2.31.1.def`](bedtools_2.31.1.def)
- **Output image:** `bedtools_2.31.1.sif`
- **GHCR URI:** `oras://ghcr.io/epigenomicscode/egc-containers/bedtools:2.31.1`
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (strict `conda-forge` + `bioconda` channels)
- **Pinned software:** `bedtools=2.31.1`
- **Install location:** `/opt/conda/bin` (on `PATH`)

---

## Pulling the Pre-Built Container (GHCR)

Download the pre-built, CI-tested `.sif` directly from GitHub Container Registry without needing `root` or building locally:
```bash
apptainer pull bedtools_2.31.1.sif oras://ghcr.io/epigenomicscode/egc-containers/bedtools:2.31.1
```

---

## Building & Testing

```bash
# Build from the definition file
apptainer build bedtools_2.31.1.sif bedtools_2.31.1.def

# Run built-in smoke tests, inspect labels, and view the embedded package manifest
apptainer test bedtools_2.31.1.sif
apptainer inspect --labels bedtools_2.31.1.sif
apptainer exec bedtools_2.31.1.sif cat /opt/egc-manifest.txt
```

---

## Usage Examples

```bash
# Check version
apptainer exec bedtools_2.31.1.sif bedtools --version

# Intersect two BED files
apptainer exec bedtools_2.31.1.sif bedtools intersect -a peaks.bed -b regions.bed > overlap.bed

# Invoke bedtools directly via %runscript
apptainer run bedtools_2.31.1.sif merge -i peaks.bed > merged.bed
```
