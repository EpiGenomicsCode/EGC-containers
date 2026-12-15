# Differential Omics R / Bioconductor Container

Portable, host-isolated **R 4.3 + Bioconductor 3.18** container for differential gene expression, differential chromatin binding, peak-to-gene annotation, and pathway enrichment on HPC clusters — designed to pair downstream of [`rnaseq_toolkit`](../rnaseq_toolkit/), [`aligner_toolkit`](../aligner_toolkit/), and [`bedtools`](../bedtools/).

Included upstream packages:
- **Differential expression & transcript import:** `DESeq2` (`1.42.0`), `edgeR` (`4.0.16`), `limma` (`3.58.1`), `tximport` (`1.30.0`), `rhdf5`, `apeglm` (`1.24.0`), `ashr`, `sva`, `EnhancedVolcano` (`1.20.0`)
- **Differential chromatin binding & interval I/O:** `DiffBind` (`3.12.0`), `csaw` (`1.36.0`), `ChIPseeker` (`1.38.0`), `GenomicRanges` (`1.54.1`), `GenomicAlignments`, `GenomicFeatures`, `rtracklayer`, `Rsamtools`
- **Gene set & pathway enrichment:** `fgsea` (`1.28.0`), `clusterProfiler` (`4.10.0`)
- **CLI, data wrangling & plotting:** `optparse`, `data.table`, `dplyr`, `tidyr`, `readr`, `tibble`, `stringr`, `ggplot2`, `ggrepel`, `pheatmap`, `RColorBrewer`, `viridis`, `patchwork`

> **Species-agnostic design:** Use `GenomicFeatures::makeTxDbFromGFF("annotation.gtf")` with your genome's GTF (yeast `sacCer3`, human `hg38`, mouse `mm39`, etc.) so the image stays compact without bundling multi-hundred-MB organism SQLite databases.

---

## Container Metadata

- **Definition file:** [`diff_omics_r_1.0.def`](diff_omics_r_1.0.def)
- **Output image:** `diff_omics_r_1.0.sif`
- **GHCR URI:** `oras://ghcr.io/epigenomicscode/egc-containers/diff_omics_r:1.0`
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (strict `conda-forge` + `bioconda` channels)
- **Install locations:**
  - `R` / `Rscript`: `/opt/conda/bin` (on `PATH`)
  - R/Bioconductor libraries: `/opt/conda/lib/R/library` (isolated from host `~/.Rprofile` and `~/R`)

---

## Pulling the Pre-Built Container (GHCR)

```bash
apptainer pull diff_omics_r_1.0.sif oras://ghcr.io/epigenomicscode/egc-containers/diff_omics_r:1.0
```

---

## Building & Testing

```bash
# Build from the definition file
apptainer build diff_omics_r_1.0.sif diff_omics_r_1.0.def

# Run built-in smoke tests, inspect labels, and view the embedded package manifest
apptainer test diff_omics_r_1.0.sif
apptainer inspect --labels diff_omics_r_1.0.sif
apptainer exec diff_omics_r_1.0.sif cat /opt/egc-manifest.txt
```

---

## Usage Examples

### Run a Batch Differential Expression Script (`DESeq2` + `tximport`)
```bash
apptainer exec --bind /projects/academic/<your_group> diff_omics_r_1.0.sif \
    Rscript run_deseq2.R \
        --samples samples.tsv \
        --tx2gene tx2gene.tsv \
        --out results/deseq2/
```

### Annotate Peaks Against Any GTF (`ChIPseeker` + `GenomicFeatures`)
```bash
apptainer exec --bind /projects/academic/<your_group> diff_omics_r_1.0.sif \
    Rscript -e '
      library(rtracklayer); library(GenomicFeatures); library(ChIPseeker)
      peaks <- import("peaks.bed")
      txdb  <- makeTxDbFromGFF("genes.gtf", format = "gtf")
      anno  <- annotatePeak(peaks, TxDb = txdb, tssRegion = c(-1000, 1000))
      write.table(as.data.frame(anno), "peaks_annotated.tsv", sep = "\t", quote = FALSE, row.names = FALSE)
    '
```

### Window-Based Differential Chromatin Binding (`csaw` + `edgeR`)
```bash
apptainer exec --bind /projects/academic/<your_group> diff_omics_r_1.0.sif \
    Rscript run_csaw_diffbind.R --bams bam_sheet.tsv --out results/csaw/
```
