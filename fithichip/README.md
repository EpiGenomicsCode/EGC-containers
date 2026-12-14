# FitHiChIP 11.0 Apptainer / Singularity Container

Portable container packaging [FitHiChIP](https://ay-lab.github.io/FitHiChIP/html/index.html) **v11.0** together with [HiC-Pro](https://nservant.github.io/HiC-Pro/) **v3.1.0** and all required Python, R, Bioconductor, and command-line genomics dependencies (`bowtie2`, `samtools`, `bedtools`, `macs2`, `cooler`, `hic-straw`, `iced`, `ucsc-bedtobigbed`, `GenomicRanges`, `edgeR`).

Upstream documentation:
- [FitHiChIP Documentation](https://ay-lab.github.io/FitHiChIP/html/index.html) & [GitHub](https://github.com/ay-lab/FitHiChIP)
- [HiC-Pro Documentation](https://nservant.github.io/HiC-Pro/) & [GitHub](https://github.com/nservant/HiC-Pro)

---

## Container Metadata

- **Definition file:** [`fithichip_11.0.def`](fithichip_11.0.def)
- **Output image:** `fithichip_11.0.sif`
- **GHCR URI:** `oras://ghcr.io/epigenomicscode/egc-containers/fithichip:11.0`
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (2-stage build; build toolchains stripped from runtime stage)
- **Pinned primary software:** `FitHiChIP=11.0`, `HiC-Pro=3.1.0`, `python=3.11`, `r-base=4.3`
- **Install locations:**
  - FitHiChIP: `/opt/FitHiChIP` (includes inlined UCSC `interact.as` schema)
  - HiC-Pro: `/usr/local/bin/HiC-Pro_3.1.0`
  - Conda binaries (`bowtie2`, `samtools`, `bedtools`, `macs2`, `cooler`, `R`, etc.): `/opt/conda/bin`
  - R/Bioconductor libraries: `/opt/conda/lib/R/library`

---

## Pulling the Pre-Built Container (GHCR)

```bash
apptainer pull fithichip_11.0.sif oras://ghcr.io/epigenomicscode/egc-containers/fithichip:11.0
```

---

## Operational Notes

- **Peak memory usage:** FitHiChIP exhibits a sharp initial memory spike (`>50 GB` RAM observed on `hg38` datasets during the first few minutes) before memory consumption drops substantially for the remainder of the run. Request sufficient `--mem` in your Slurm script accordingly.
- **Runtime:** Full genome-wide runs can take several hours; execute inside a batch job or detachable session.
- **Paths inside `config.txt`:** The CLI path to `config.txt` may be relative or absolute (resolved automatically by `%runscript`), **but all file and directory paths *inside* `config.txt`** (e.g., `ValidPairs`, `PeakFile`, `OutDir`, `ChrSizeFile`) **must be absolute paths**, because FitHiChIP executes from `/opt/FitHiChIP` inside the read-only image. Bind-mount (`--bind`) any host directories referenced in `config.txt` that fall outside your default bind paths.

---

## Building & Testing

Pre-compiled Conda/Bioconductor binaries installed via `micromamba` make local builds much faster than compiling CRAN/Bioconductor from source:
```bash
# Build the container image
apptainer build fithichip_11.0.sif fithichip_11.0.def

# Run built-in smoke tests (checks CLI tools, HiC-Pro internals, Python modules, and R packages)
apptainer test fithichip_11.0.sif

# Inspect metadata labels, built-in help, and embedded package manifest
apptainer inspect --labels fithichip_11.0.sif
apptainer run-help fithichip_11.0.sif
apptainer exec fithichip_11.0.sif cat /opt/egc-manifest.txt
```

---

## Usage Examples

```bash
# Run FitHiChIP with a configuration file (see FitHiChIP configuration docs for format details)
apptainer run --bind /projects/academic/<your_group> fithichip_11.0.sif path/to/config.txt
```

See the [FitHiChIP Configuration Guide](https://ay-lab.github.io/FitHiChIP/html/usage/configuration.html) for configuration file parameters.
