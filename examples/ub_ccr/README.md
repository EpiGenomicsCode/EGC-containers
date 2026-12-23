# Running `EGC-containers` on UB CCR (`ub-hpc`)

These Slurm templates are tailored to the **University at Buffalo Center for Computational Research (CCR)** (`ub-hpc` cluster). See the official [UB CCR Documentation](https://docs.ccr.buffalo.edu/en/latest/) for full cluster policies and partition limits.

---

## Key UB CCR Container Guidelines

1. **Store shared `.sif` images in `/projects/academic/<your_group>/containers/`**
   - Avoid storing `.sif` files in your home directory (`/user/<username>`), which has a **25 GB quota**.
   - Keep the version embedded in every `.sif` filename (e.g., `aligner_toolkit_1.1.sif`, `deeptools_3.5.6.sif`) so Slurm scripts and logs automatically record exact software versions.

2. **Redirect Apptainer cache & temp dirs to `$SLURMTMPDIR`**
   - Always set these in your Slurm scripts (or before pulling containers on a compute node) so caches don't fill your home quota or the compute node's root `/tmp`:
     ```bash
     export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
     export APPTAINER_TMPDIR="${SLURMTMPDIR}"
     ```

3. **Bind automounted project paths and `$SLURMTMPDIR` explicitly**
   - `/projects` is automounted on CCR, and `/vscratch` has been **decommissioned**. Always pass the full group project path plus `$SLURMTMPDIR` via `--bind` (`-B`):
     ```bash
     apptainer exec -B "/projects/academic/${GROUP},${SLURMTMPDIR}" "${SIF}" ...
     ```

4. **Stage heavy temporary files in `$SLURMTMPDIR`**
   - `$SLURMTMPDIR` maps to fast node-local `/scratch/<jobid>` storage and is automatically cleaned up when the job finishes.
   - Point high-I/O temp options (`STAR --outTmpDir`, `picard TMP_DIR=`, `samtools sort -T`) to `$SLURMTMPDIR` instead of `/tmp`.

5. **Pulling pre-built `.sif` files from GHCR**
   - **Recommended:** On a compute node (or interactive Slurm session) with `APPTAINER_CACHEDIR` pointed to `$SLURMTMPDIR`, pull a single image or all 13 images with [`pull_all_containers.sh`](pull_all_containers.sh):
     ```bash
     # Pull one container
     APPTAINER_CACHEDIR="${SLURMTMPDIR}" apptainer pull \
       "/projects/academic/${GROUP}/containers/qc_trim_toolkit_1.0.sif" \
       oras://ghcr.io/epigenomicscode/egc-containers/qc_trim_toolkit:1.0

     # Pull all 13 version-pinned EGC containers (skips existing .sif files)
     bash pull_all_containers.sh "/projects/academic/${GROUP}/containers"

     # Refresh / overwrite existing .sif files in place
     bash pull_all_containers.sh --force "/projects/academic/${GROUP}/containers"
     ```
   - **Building from `.def`:** Apptainer builds are restricted on CCR login nodes, and unprivileged `--fakeroot` on compute nodes often fails on `%post` recipes using `apt-get`. Build via **GitHub Actions CI** or on a local Linux machine with `sudo`, then transfer the tested `.sif` image to `/projects/academic/<your_group>/containers/`.

---

## Included Templates & Helper Scripts

| Script | Container | Workflow |
| --- | --- | --- |
| [`pull_all_containers.sh`](pull_all_containers.sh) | All 13 `.sif` images | Pulls every version-pinned EGC container from GHCR into a shared directory (`--force` to refresh) |
| [`qc_trim_reads.slurm`](qc_trim_reads.slurm) | `qc_trim_toolkit_1.0.sif` | Raw `FastQC` → `fastp` paired trimming → trimmed `FastQC` → `MultiQC` |
| [`align_and_dedup.slurm`](align_and_dedup.slurm) | `aligner_toolkit_1.1.sif` | `bwa mem` → `samtools sort` (`$SLURMTMPDIR`) → `picard MarkDuplicates` |
| [`peak_calling_chipexo_chipseq.slurm`](peak_calling_chipexo_chipseq.slurm) | `peak_calling_toolkit_1.0.sif` | `EGC-genetrack` pipeline + `EGC-chexmix` (with bundled `MEME`) + `MACS3` paired-end peak calling |
| [`deeptools_chipexo_bigwig.slurm`](deeptools_chipexo_bigwig.slurm) | `deeptools_3.5.6.sif` | Stranded 5' Read 1 (`ChIP-exo` / `PRO-cap`) bigWig tracks via `bamCoverage` |
| [`scriptmanager_chipexo_pileup.slurm`](scriptmanager_chipexo_pileup.slurm) | `scriptmanager_samtools_1.3.sif` | `samtools index` → `scriptmanager expand-bed` → `tag-pileup` (5' Read 1 composite & CDT) → `bgzip`/`tabix` |
| [`meme_mpi_parallel.slurm`](meme_mpi_parallel.slurm) | `meme_5.5.8_mpi.sif` | Multi-core OpenMPI `meme -p` / `meme-chip -meme-p` on a single compute node |
| [`rnaseq_star_quant.slurm`](rnaseq_star_quant.slurm) | `rnaseq_toolkit_1.0.sif` | `STAR` alignment (`--outTmpDir $SLURMTMPDIR/star_tmp`) + `featureCounts` + `salmon quant` |
| [`diff_omics_deseq2.slurm`](diff_omics_deseq2.slurm) | `diff_omics_r_1.0.sif` | Host-isolated `Rscript` batch differential expression / chromatin binding (`DESeq2`, `edgeR`, `csaw`) |
| [`fithichip_loops.slurm`](fithichip_loops.slurm) | `fithichip_11.0.sif` | Auto-generates absolute-path FitHiChIP config and calls chromatin loops (`64G` RAM) |

### Submitting a Job
Edit the `GROUP`, `SIF`, and input/output path variables at the top of any template, then submit:
```bash
sbatch qc_trim_reads.slurm
```
