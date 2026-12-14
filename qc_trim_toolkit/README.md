# QC & Trimming Toolkit Apptainer / Singularity Container

Portable container bundling standard FASTQ quality control, adapter trimming, parallel gzip compression, and aggregated QC reporting tools via `micromamba` (`conda-forge` + `bioconda`).

Included upstream software:
- [FastQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/) (`v0.12.1`)
- [MultiQC](https://multiqc.info/) (`v1.27`)
- [fastp](https://github.com/OpenGene/fastp) (`v0.24.0`)
- [Cutadapt](https://cutadapt.readthedocs.io/) (`v5.0`)
- [Trim Galore](https://github.com/FelixKrueger/TrimGalore) (`v0.6.10`)
- [pigz](https://zlib.net/pigz/) (`v2.8`)

---

## Container Metadata

- **Definition file:** [`qc_trim_toolkit_1.0.def`](qc_trim_toolkit_1.0.def)
- **Output image:** `qc_trim_toolkit_1.0.sif`
- **GHCR URI:** `oras://ghcr.io/epigenomicscode/egc-containers/qc_trim_toolkit:1.0`
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (strict `conda-forge` + `bioconda` channels)
- **Install location:** `/opt/conda/bin` (on `PATH`)

---

## Pulling the Pre-Built Container (GHCR)

Download the pre-built, CI-tested `.sif` directly from GitHub Container Registry without needing `root` or building locally:
```bash
apptainer pull qc_trim_toolkit_1.0.sif oras://ghcr.io/epigenomicscode/egc-containers/qc_trim_toolkit:1.0
```

---

## Building & Testing

```bash
# Build from the definition file
apptainer build qc_trim_toolkit_1.0.sif qc_trim_toolkit_1.0.def

# Run built-in smoke tests, inspect labels, and view the embedded package manifest
apptainer test qc_trim_toolkit_1.0.sif
apptainer inspect --labels qc_trim_toolkit_1.0.sif
apptainer exec qc_trim_toolkit_1.0.sif cat /opt/egc-manifest.txt
```

---

## Usage Examples

### FastQC + MultiQC Report
```bash
mkdir -p qc_raw multiqc_out
apptainer exec qc_trim_toolkit_1.0.sif fastqc -t 4 -o qc_raw sample_R1.fastq.gz sample_R2.fastq.gz
apptainer exec qc_trim_toolkit_1.0.sif multiqc qc_raw -o multiqc_out
```

### Paired-End Adapter Trimming with `fastp`
```bash
apptainer exec qc_trim_toolkit_1.0.sif fastp \
    -i sample_R1.fastq.gz \
    -I sample_R2.fastq.gz \
    -o sample_R1.trimmed.fastq.gz \
    -O sample_R2.trimmed.fastq.gz \
    --detect_adapter_for_pe \
    -w 8 \
    -j sample_fastp.json \
    -h sample_fastp.html
```

### Paired-End Adapter Trimming with `Trim Galore` (Cutadapt + FastQC)
```bash
mkdir -p trimmed
apptainer exec qc_trim_toolkit_1.0.sif trim_galore \
    --paired \
    --cores 4 \
    --fastqc \
    -o trimmed \
    sample_R1.fastq.gz sample_R2.fastq.gz
```

### Explicit Adapter Trimming with `Cutadapt`
```bash
apptainer exec qc_trim_toolkit_1.0.sif cutadapt \
    -j 4 \
    -a AGATCGGAAGAGCACACGTCTGAACTCCAGTCA \
    -A AGATCGGAAGAGCGTCGTGTAGGGAAAGAGTGT \
    -q 20 -m 25 \
    -o sample_R1.cut.fastq.gz \
    -p sample_R2.cut.fastq.gz \
    sample_R1.fastq.gz sample_R2.fastq.gz
```
