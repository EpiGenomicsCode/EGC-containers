# Peak Calling Toolkit Apptainer / Singularity Container

Multi-stage, reproducible epigenomics peak-calling container bundling **10 complementary peak callers** covering ChIP-exo, ChIP-seq, ATAC-seq, CUT&RUN, CUT&Tag, MNase-seq, and broad histone modification domains — alongside `MEME 5.5.8` (for `EGC-chexmix` motif-subtype discovery), `samtools`, `htslib`, `bedtools`, `bedGraphToBigWig`, and `pigz`.

---

## Assay-to-Caller Quick Guide

| Assay / Biological Signal | Recommended Callers | CLI Command(s) |
| --- | --- | --- |
| **ChIP-exo / ChIP-nexus** (base-pair crosslink resolution & motif subtypes) | [`EGC-genetrack`](https://github.com/EpiGenomicsCode/EGC-genetrack) `3.0.0`, [`EGC-chexmix`](https://github.com/EpiGenomicsCode/EGC-chexmix) `1.0`, `MultiGPS` `0.74` | `egc-genetrack` (`genetrack`, `cwpair`, `repmatch`), `chexmix`, `multigps` |
| **ChIP-seq** (narrow TF peaks & general broad marks) | `MACS3` `3.0.4`, `MACS2` `2.2.9.1`, `HOMER` `5.1`, `MultiGPS` `0.74` | `macs3`, `macs2`, `makeTagDirectory` / `findPeaks`, `multigps` |
| **ATAC-seq** (open chromatin & nucleosome-free regions) | `MACS3` (`callpeak`, `hmmratac`), `Genrich` `0.6.2`, `MACS2` | `macs3`, `Genrich` (`genrich`), `macs2` |
| **CUT&RUN / CUT&Tag** (sparse-background cleavage profiling) | `SEACR` `1.3`, `GoPeaks` `1.0.0`, `MACS3` | `SEACR_1.3.sh` (`seacr`), `gopeaks`, `macs3` |
| **Broad histone domains** (`H3K27me3`, `H3K36me3`, `H3K9me3`) | `epic2` `0.0.54` (modern SICER successor), `MACS3 --broad`, `HOMER -style histone` | `epic2`, `macs3`, `findPeaks` |
| **MNase-seq** (nucleosome dyad positioning) | `EGC-genetrack` `3.0.0` | `egc-genetrack`, `genetrack` |

Bundled workflow helpers: `meme 5.5.8` (with `openjdk 17`), `samtools`, `htslib` (`bgzip`, `tabix`), `bedtools 2.31.1`, `ucsc-bedgraphtobigwig`, and `pigz 2.8`.

---

## Container Metadata

- **Definition file:** [`peak_calling_toolkit_1.0.def`](peak_calling_toolkit_1.0.def)
- **Output image:** `peak_calling_toolkit_1.0.sif`
- **GHCR URI:** `oras://ghcr.io/epigenomicscode/egc-containers/peak_calling_toolkit:1.0`
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (2-stage Apptainer build; strict `conda-forge` + `bioconda` channels)
- **Install locations:**
  - Conda stack + `EGC-genetrack`: `/opt/conda/bin`
  - `EGC-chexmix` shadow JAR: `/opt/chexmix/chexmix.jar` (wrapped by `/usr/local/bin/chexmix`)
  - Convenience wrappers/symlinks: `/usr/local/bin/genrich` → `Genrich`, `/usr/local/bin/seacr` wrapper → `/opt/conda/bin/SEACR_1.3.sh` (preserves `dirname $0` for `SEACR_1.3.R`)

> **Read-only `.sif` Numba cache handling:** `EGC-genetrack` uses Numba `@njit(cache=True)`. This container installs a `sitecustomize.py` hook that automatically routes `NUMBA_CACHE_DIR` to `${SLURMTMPDIR:-/tmp}/egc_numba_<uid>` when unset, avoiding read-only filesystem errors and multi-user `/tmp` collisions on HPC compute nodes.

---

## Pulling the Pre-Built Container (GHCR)

```bash
apptainer pull peak_calling_toolkit_1.0.sif oras://ghcr.io/epigenomicscode/egc-containers/peak_calling_toolkit:1.0
```

---

## Building & Testing

```bash
# Build from the definition file
apptainer build peak_calling_toolkit_1.0.sif peak_calling_toolkit_1.0.def

# Run built-in smoke tests, inspect labels, and view the embedded package manifest
apptainer test peak_calling_toolkit_1.0.sif
apptainer inspect --labels peak_calling_toolkit_1.0.sif
apptainer exec peak_calling_toolkit_1.0.sif cat /opt/egc-manifest.txt

# Run synthetic ChIP-exo / ChIP-seq functional tests (from repository root)
bash tests/test_peak_calling_toolkit.sh peak_calling_toolkit_1.0.sif
```

---

## Usage Examples

### 1. `EGC-genetrack` (ChIP-exo / MNase-seq Peak Calling, CW-Pairing & Replicate Matching)
```bash
# Full end-to-end BAM -> GeneTrack -> CWPair -> RepMatch pipeline across replicates
apptainer exec peak_calling_toolkit_1.0.sif egc-genetrack pipeline \
    -o genetrack_out \
    -s 5 -e 20 -F 1 \
    --cwpair-max-qvalue 0.05 \
    --repmatch-distance 50 \
    rep1.bam rep2.bam

# Or invoke individual subcommands directly
apptainer exec peak_calling_toolkit_1.0.sif genetrack -s 5 -e 20 -F 1 sample.idx
apptainer exec peak_calling_toolkit_1.0.sif cwpair -m l -u 100 sample_peaks.gff
apptainer exec peak_calling_toolkit_1.0.sif repmatch -d 50 rep1_cwpair.gff rep2_cwpair.gff
```

### 2. `EGC-chexmix` (ChIP-exo Binding Event & Motif-Subtype Discovery)
`chexmix` forwards both `JAVA_OPTS` and leading `-X*`/`-D*` flags to `java -Djava.awt.headless=true` and automatically finds the bundled `meme 5.5.8` on `PATH`:
```bash
apptainer exec peak_calling_toolkit_1.0.sif chexmix -Xmx20G \
    --threads 8 \
    --geninfo hg38.chrom.sizes \
    --seq genomes/hg38_chroms/ \
    --expt chipexo_rep1.bam \
    --ctrl control.bam \
    --format BAM \
    --out chexmix_out/sample
```

### 3. `MACS3` & `MACS2` (Narrow, Broad & ATAC-seq `hmmratac`)
```bash
# Paired-end ChIP-seq / ATAC-seq narrow peaks with MACS3
apptainer exec peak_calling_toolkit_1.0.sif macs3 callpeak \
    -t sample.bam -c input.bam \
    -f BAMPE -g hs -q 0.05 \
    --outdir macs3_out -n sample

# ATAC-seq nucleosome-free & nucleosome regions via MACS3 hmmratac
apptainer exec peak_calling_toolkit_1.0.sif macs3 hmmratac \
    -i atac_sorted.bam -f BAMPE \
    --outdir hmmratac_out -n atac

# Legacy MACS2 callpeak (e.g., reproducing published ChIP-seq / broad peaks)
apptainer exec peak_calling_toolkit_1.0.sif macs2 callpeak \
    -t sample.bam -c input.bam \
    -f BAMPE -g hs --broad --broad-cutoff 0.1 \
    --outdir macs2_out -n sample_broad
```

### 4. `Genrich` (ATAC-seq & Multi-Replicate Peak Calling)
`Genrich` expects **queryname-sorted** BAMs (`samtools sort -n`):
```bash
apptainer exec peak_calling_toolkit_1.0.sif bash -c '
  samtools sort -n -@ 4 -o rep1.ns.bam rep1.bam
  samtools sort -n -@ 4 -o rep2.ns.bam rep2.bam
  Genrich -t rep1.ns.bam,rep2.ns.bam -o atac_genrich.narrowPeak -j -y -r -e chrM -v
'
```

### 5. `SEACR` & `GoPeaks` (CUT&RUN / CUT&Tag)
```bash
# SEACR (bedGraph input from paired-end fragments; uses bundled bedtools + R + bc)
apptainer exec peak_calling_toolkit_1.0.sif bash -c '
  bedtools genomecov -ibam cutnrun.bam -bg -pc > cutnrun.fragments.bedgraph
  SEACR_1.3.sh cutnrun.fragments.bedgraph 0.01 non stringent seacr_out/sample
'

# GoPeaks (directly on coordinate-sorted, indexed paired-end BAMs)
apptainer exec peak_calling_toolkit_1.0.sif gopeaks \
    -b cutntag.bam -c igg_ctrl.bam \
    -o gopeaks_out/sample
```

### 6. `epic2` (Broad Histone Modification Domains)
```bash
apptainer exec peak_calling_toolkit_1.0.sif epic2 \
    -t h3k27me3.bam -c input.bam \
    --chromsizes hg38.chrom.sizes \
    --effective-genome-fraction 0.85 \
    --guess-bampe \
    --bin-size 200 --gaps-allowed 3 \
    -o epic2_out/h3k27me3_domains.bed
```

### 7. `HOMER` (Tag Directories, Factor/Histone Peaks & Peak Annotation)
```bash
apptainer exec peak_calling_toolkit_1.0.sif bash -c '
  makeTagDirectory homer_tags/treat treat.bam
  makeTagDirectory homer_tags/ctrl  ctrl.bam
  findPeaks homer_tags/treat -style factor -i homer_tags/ctrl -o homer_peaks.txt
'
```
*(Note: HOMER pre-configured genome data packages are not baked into the image to keep `.sif` size compact; bind a shared host HOMER data directory when running genome-dependent annotation steps.)*

### 8. `MultiGPS` (Multi-Condition ChIP-seq / ChIP-exo Binding Discovery)
```bash
apptainer exec peak_calling_toolkit_1.0.sif multigps \
    --threads 8 \
    --geninfo hg38.chrom.sizes \
    --design design.txt \
    --out multigps_out
```
