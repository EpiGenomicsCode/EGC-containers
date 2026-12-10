# EGC-containers

This repository provides a collection of **Singularity / Apptainer definition files (`.def`)** for reproducible epigenomics and genomics workflows in the EGC across HPC (e.g., SLURM / ROAR) and HTC (e.g., OSG / HTCondor) systems.

---

## Container Catalog

| Container | Definition File(s) | Included Tools & Versions | Primary Use Cases |
| --- | --- | --- | --- |
| [`aligner_toolkit`](aligner_toolkit/) | [`aligner_toolkit.def`](aligner_toolkit/aligner_toolkit.def) | `bowtie2` 2.5.4, `bwa` 0.7.18, `minimap2` 2.28, `STAR` 2.7.11b, `samtools` 1.21, `picard` 3.1.1 | Short- and long-read alignment, BAM sorting/indexing, duplicate marking |
| [`bedtools`](bedtools/) | [`bedtools_2.31.1.def`](bedtools/bedtools_2.31.1.def) | `bedtools` 2.31.1 | Genomic interval arithmetic, intersections, and coverage tracks |
| [`bowtie2`](bowtie2/) | [`bowtie2_2.5.4.def`](bowtie2/bowtie2_2.5.4.def) | `bowtie2` 2.5.4 | Short-read genome alignment and index building |
| [`deepTools`](deepTools/) | [`deeptools_3.5.6.def`](deepTools/deeptools_3.5.6.def) | `deepTools` 3.5.6 | BAM-to-bigWig signal tracks (ATAC-seq, ChIP-seq, ChIP-exo, PRO-cap, MNase-seq), heatmaps, profile plots |
| [`fithichip`](fithichip/) | [`fithichip.def`](fithichip/fithichip.def) | `FitHiChIP` 11.0, `HiC-Pro` 3.1.0 (+ `bowtie2`, `samtools`, `bedtools`, `macs2`, `cooler`, `hic-straw`, `iced`, R `GenomicRanges`/`edgeR`) | HiChIP chromatin loop calling and differential loop analysis |
| [`meme`](meme/) | [`meme-suite_5.5.8.def`](meme/meme-suite_5.5.8.def), [`meme-suite_5.5.8_MPI.def`](meme/meme-suite_5.5.8_MPI.def) | `MEME Suite` 5.5.8 (Bioconda build & OpenMPI source build for parallel `meme -p`) | De novo motif discovery and motif scanning (`meme`, `meme-chip`, `fimo`, `tomtom`) |
| [`rna-seq_toolkit`](rna-seq_toolkit/) | [`rna-seq_toolkit.def`](rna-seq_toolkit/rna-seq_toolkit.def) | `STAR` 2.7.11b, `salmon` 1.10.3, `kallisto` 0.51.1, `samtools` 1.21, `HTSeq` 2.0.9, `subread` (`featureCounts`) 2.1.1 | Splice-aware RNA-seq alignment, read counting, and alignment-free transcript quantification |
| [`scriptmanager_samtools`](scriptmanager_samtools/) | [`scriptmanager_samtools.def`](scriptmanager_samtools/scriptmanager_samtools.def) | `ScriptManager` 0.15, `samtools` 1.21, `htslib` (`bgzip`, `tabix`) 1.21 | Epigenomics coordinate/BAM/figure processing and HTCondor/OSG workflows |

---

## Quick Start

### Singularity vs. Apptainer
`apptainer` and `singularity` CLI subcommands (`build`, `test`, `exec`, `run`, `shell`) are interchangeable. Substitute `apptainer` anywhere `singularity` is shown below.

### Building and Testing a Container
```bash
# Build a container image (.sif) from a definition file
# On HPC systems without root, pass --fakeroot if supported by your cluster
singularity build <image.sif> <container>/<recipe.def>

# Run the built-in smoke test suite
singularity test <image.sif>
```

### Running Tools
```bash
# Execute a specific tool inside a container
singularity exec <image.sif> <tool> [arguments...]

# Print a container's included tools / help text
singularity run-help <image.sif>
```

### HPC Bind Mounts
By default, Singularity/Apptainer mounts your `$HOME` and current working directory, but cluster scratch or group storage paths may not be visible inside the container unless explicitly bound:

```bash
# Per-command bind mount
singularity exec --bind /scratch,/storage/group <image.sif> <tool> [arguments...]

# Or set once per session / job script
export APPTAINER_BINDPATH="/scratch,/storage/group"
```

### Host Environment Isolation
All recipes preconfigure host-leakage guards (`PYTHONNOUSERSITE=1`, cleared `PYTHONPATH`, `LD_LIBRARY_PATH`, `PERL5LIB`/`PERL_LOCAL_LIB_ROOT`, and isolated R user libraries/profiles in `fithichip`) so host modules or `~/.local` packages do not collide with container libraries. For strict isolation on heavily customized cluster environments, you can additionally pass `--cleanenv` (`-e`):

```bash
singularity exec --cleanenv <image.sif> <tool> [arguments...]
```
