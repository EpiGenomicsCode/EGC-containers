# Using `EGC-containers` with Nextflow & Snakemake

Both **Nextflow** and **Snakemake** natively pull Apptainer/Singularity `.sif` images directly from GHCR via `oras://ghcr.io/epigenomicscode/egc-containers/<target>:<tag>`.

---

## Nextflow

Include [`nextflow.config`](nextflow.config) in your run and tag each Nextflow process with the matching `label` (`qc_trim`, `align`, `peak_calling`, `rnaseq`, `bedtools`, `bowtie2`, `deeptools`, `diff_omics_r`, `scriptmanager`, `ucsc_kent`, `meme`, `meme_mpi`, `fithichip`):

```bash
# Share one cached .sif directory across all lab runs (avoids filling $HOME quota)
export NXF_APPTAINER_CACHEDIR="/projects/academic/<your_group>/containers/nxf_cache"
mkdir -p "${NXF_APPTAINER_CACHEDIR}"

nextflow run main.nf -c examples/workflows/nextflow.config
```

In `main.nf`:
```groovy
process ALIGN_AND_SORT {
    label 'align'
    cpus 8
    ...
}
```

---

## Snakemake

See [`Snakefile`](Snakefile) for a complete 4-stage `fastp` → `bwa mem | samtools sort` → `bamCoverage` + `macs3 callpeak` pipeline using per-rule `container: "oras://..."` directives:

```bash
# Snakemake >= 8
snakemake -s examples/workflows/Snakefile \
    --cores 8 \
    --software-deployment-method apptainer \
    --apptainer-prefix "/projects/academic/<your_group>/containers/snakemake_cache" \
    --apptainer-args "--bind /projects/academic/<your_group>"

# Snakemake 7
snakemake -s examples/workflows/Snakefile \
    --cores 8 \
    --use-singularity \
    --singularity-prefix "/projects/academic/<your_group>/containers/snakemake_cache" \
    --singularity-args "--bind /projects/academic/<your_group>"
```

---

## Immutable Tag Pinning for Publications

Every CI build pushes **two** GHCR tags for each container:
- **Version tag** (tracks the latest patch build of that upstream version):
  `oras://ghcr.io/epigenomicscode/egc-containers/bedtools:2.31.1`
- **Immutable commit-pinned tag** (never overwritten even if the `.def` recipe is later rebuilt):
  `oras://ghcr.io/epigenomicscode/egc-containers/bedtools:2.31.1-<7-char-git-sha>`

Check any CI workflow run's **Summary** tab to copy the exact immutable tag and `.sif` `SHA256` digest for manuscript reproducibility tables.
