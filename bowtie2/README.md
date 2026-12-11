# Bowtie2 2.5.4 Apptainer / Singularity Container

Portable container packaging [Bowtie2](https://github.com/BenLangmead/bowtie2) **v2.5.4** from [Bioconda](https://bioconda.github.io/), including `bowtie2`, `bowtie2-build`, and `bowtie2-inspect` on `PATH`.

---

## Container Metadata

- **Definition file:** [`bowtie2_2.5.4.def`](bowtie2_2.5.4.def)
- **Output image:** `bowtie2_2.5.4.sif`
- **Base image:** `continuumio/miniconda3:23.5.2-0`
- **Pinned software:** `bowtie2=2.5.4`
- **Install location:** `/opt/conda/bin` (on `PATH`)

---

## Building & Testing

```bash
# Build the container image
apptainer build bowtie2_2.5.4.sif bowtie2_2.5.4.def

# Run built-in smoke tests and inspect labels
apptainer test bowtie2_2.5.4.sif
apptainer inspect --labels bowtie2_2.5.4.sif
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
