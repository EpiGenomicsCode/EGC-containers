# Bowtie2 2.5.4 Apptainer / Singularity Container

Portable container packaging [Bowtie2](https://github.com/BenLangmead/bowtie2) **v2.5.4** from [Bioconda](https://bioconda.github.io/), including `bowtie2`, `bowtie2-build`, and `bowtie2-inspect` on `PATH`.

---

## Container Metadata

- **Definition file:** [`bowtie2_2.5.4.def`](bowtie2_2.5.4.def)
- **Output image:** `bowtie2_2.5.4.sif`
- **GHCR URI:** `oras://ghcr.io/epigenomicscode/egc-containers/bowtie2:2.5.4`
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (strict `conda-forge` + `bioconda` channels)
- **Pinned software:** `bowtie2=2.5.4`
- **Install location:** `/opt/conda/bin` (on `PATH`)

---

## Pulling the Pre-Built Container (GHCR)

```bash
apptainer pull bowtie2_2.5.4.sif oras://ghcr.io/epigenomicscode/egc-containers/bowtie2:2.5.4
```

---

## Building & Testing

```bash
# Build the container image
apptainer build bowtie2_2.5.4.sif bowtie2_2.5.4.def

# Run built-in smoke tests, inspect labels, and view the embedded package manifest
apptainer test bowtie2_2.5.4.sif
apptainer inspect --labels bowtie2_2.5.4.sif
apptainer exec bowtie2_2.5.4.sif cat /opt/egc-manifest.txt
```

---

## Usage Examples

```bash
# Display Bowtie2 usage
apptainer exec bowtie2_2.5.4.sif bowtie2 --help

# Build a genome index
apptainer exec bowtie2_2.5.4.sif bowtie2-build reference.fa genome_index

# Align paired-end reads
apptainer exec bowtie2_2.5.4.sif bowtie2 -p 8 -x genome_index -1 reads_1.fq.gz -2 reads_2.fq.gz -S aligned.sam
```
