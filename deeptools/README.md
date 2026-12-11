# deepTools 3.5.6 Apptainer / Singularity Container

Portable container packaging [deepTools](https://deeptools.readthedocs.io/en/latest/) **v3.5.6** from [Bioconda](https://bioconda.github.io/), providing `bamCoverage`, `bamCompare`, `computeMatrix`, `plotHeatmap`, `plotProfile`, and related signal-processing utilities on `PATH`.

---

## Container Metadata

- **Definition file:** [`deeptools_3.5.6.def`](deeptools_3.5.6.def)
- **Output image:** `deeptools_3.5.6.sif`
- **Base image:** `continuumio/miniconda3:23.5.2-0`
- **Pinned software:** `deeptools=3.5.6`
- **Install location:** `/opt/conda/bin` (on `PATH`)

---

## Building & Testing

```bash
# Build the container image
apptainer build deeptools_3.5.6.sif deeptools_3.5.6.def

# Run built-in smoke tests and inspect labels
apptainer test deeptools_3.5.6.sif
apptainer inspect --labels deeptools_3.5.6.sif
```

---

## Usage Examples

### Check Version
```bash
apptainer exec deeptools_3.5.6.sif deeptools --version
```

### Midpoint-Based Assays (ATAC-seq, Histone ChIP-seq, MNase-seq)
```bash
mkdir -p logs
apptainer exec deeptools_3.5.6.sif bamCoverage \
    -b input.bam \
    -o output.bw \
    --outFileFormat bigwig \
    --binSize 1 \
    --minMappingQuality 1 \
    --centerReads \
    --normalizeUsing CPM > logs/coverage.log 2>&1
```

### Stranded High-Resolution 5' Read 1 Assays (ChIP-exo, PRO-cap)
```bash
mkdir -p logs
apptainer exec deeptools_3.5.6.sif bamCoverage \
    -b input.bam \
    -o output_forward.bw \
    --outFileFormat bigwig \
    --binSize 1 \
    --minMappingQuality 1 \
    --samFlagInclude 64 \
    --samFlagExclude 16 \
    --Offset 1 \
    --smoothLength 10 \
    --normalizeUsing CPM > logs/forward.log 2>&1

apptainer exec deeptools_3.5.6.sif bamCoverage \
    -b input.bam \
    -o output_reverse.bw \
    --outFileFormat bigwig \
    --binSize 1 \
    --minMappingQuality 1 \
    --samFlagInclude 80 \
    --Offset 1 \
    --smoothLength 10 \
    --normalizeUsing CPM > logs/reverse.log 2>&1
```
