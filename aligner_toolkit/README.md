# Aligner Toolkit Apptainer / Singularity Container

Portable container bundling the primary short- and long-read NGS aligners alongside `samtools` and `Picard` so multi-step alignment, sorting, indexing, and duplicate-marking pipelines run inside a single image.

Included upstream software:
- [Bowtie2](https://github.com/BenLangmead/bowtie2) (`v2.5.4`)
- [BWA](https://github.com/lh3/bwa) (`v0.7.18`)
- [minimap2](https://github.com/lh3/minimap2) (`v2.28`)
- [STAR](https://github.com/alexdobin/STAR) (`v2.7.11b`)
- [samtools](https://www.htslib.org/) (`v1.21`)
- [HTSlib](https://www.htslib.org/) (`v1.21`: `bgzip`, `tabix`)
- [Picard](https://broadinstitute.github.io/picard/) (`v3.1.1`)
- [pigz](https://zlib.net/pigz/) (`v2.8`)

---

## Container Metadata

- **Definition file:** [`aligner_toolkit_1.1.def`](aligner_toolkit_1.1.def)
- **Output image:** `aligner_toolkit_1.1.sif`
- **GHCR URI:** `oras://ghcr.io/epigenomicscode/egc-containers/aligner_toolkit:1.1`
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (strict `conda-forge` + `bioconda` channels)
- **Install location:** `/opt/conda/bin` (on `PATH`)

---

## Pulling the Pre-Built Container (GHCR)

```bash
apptainer pull aligner_toolkit_1.1.sif oras://ghcr.io/epigenomicscode/egc-containers/aligner_toolkit:1.1
```

---

## Building & Testing

```bash
# Build the container image
apptainer build aligner_toolkit_1.1.sif aligner_toolkit_1.1.def

# Run built-in smoke tests, inspect labels, and view the embedded package manifest
apptainer test aligner_toolkit_1.1.sif
apptainer inspect --labels aligner_toolkit_1.1.sif
apptainer exec aligner_toolkit_1.1.sif cat /opt/egc-manifest.txt
```

---

## Usage Examples

### Individual Tool Invocations
```bash
apptainer exec aligner_toolkit_1.1.sif bowtie2 --version
apptainer exec aligner_toolkit_1.1.sif bwa
apptainer exec aligner_toolkit_1.1.sif minimap2 --version
apptainer exec aligner_toolkit_1.1.sif STAR --version
apptainer exec aligner_toolkit_1.1.sif samtools --version
```

### Picard MarkDuplicates
```bash
apptainer exec aligner_toolkit_1.1.sif picard MarkDuplicates \
    I=sorted.bam \
    O=dedup.bam \
    M=dedup_metrics.txt \
    CREATE_INDEX=true \
    VALIDATION_STRINGENCY=SILENT
```

### Piped Alignment & Deduplication in a Single Container Call
```bash
apptainer exec aligner_toolkit_1.1.sif bash -c '
  bwa mem -t 8 ref.fa R1.fastq.gz R2.fastq.gz \
    | samtools sort -@ 4 -o sorted.bam -
  samtools index sorted.bam
  picard MarkDuplicates \
    I=sorted.bam \
    O=dedup.bam \
    M=dedup_metrics.txt \
    CREATE_INDEX=true
'
```

### Interactive Piped Bowtie2 → Samtools Workflow
```bash
apptainer exec aligner_toolkit_1.1.sif bash -c '
  bowtie2 -x ref/genome_index -1 reads_1.fq -2 reads_2.fq \
    | samtools view -bS - \
    | samtools sort -o aligned.sorted.bam -
  samtools index aligned.sorted.bam
'
```
