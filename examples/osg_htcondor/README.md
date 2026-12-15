# Running `EGC-containers` on OSG / HTCondor

These templates demonstrate high-throughput fan-out execution on the **Open Science Pool (OSPool / OSG)** or any HTCondor cluster with Apptainer/Singularity container support.

## Setup

1. **Pull `scriptmanager_samtools_1.3.sif` into your OSDF data directory** (on an OSPool access point):
   ```bash
   mkdir -p /ospool/ap21/data/$USER/containers logs
   apptainer pull \
     /ospool/ap21/data/$USER/containers/scriptmanager_samtools_1.3.sif \
     oras://ghcr.io/epigenomicscode/egc-containers/scriptmanager_samtools:1.3
   ```
   *(If your HTCondor access point supports direct ORAS container URIs, you can also set `container_image = oras://ghcr.io/epigenomicscode/egc-containers/scriptmanager_samtools:1.3` directly in [`scriptmanager_pileup.sub`](scriptmanager_pileup.sub).)*

2. **Create a sample table (`samples.txt`)**:
   ```text
   sample1  sample1.bam  motif_centers.bed
   sample2  sample2.bam  motif_centers.bed
   ```

3. **Update `container_image` in [`scriptmanager_pileup.sub`](scriptmanager_pileup.sub) and submit**:
   ```bash
   condor_submit scriptmanager_pileup.sub
   ```

## Included Files

| File | Purpose |
| --- | --- |
| [`scriptmanager_pileup.sub`](scriptmanager_pileup.sub) | HTCondor container-universe submit file using `scriptmanager_samtools_1.3.sif` |
| [`run_scriptmanager.sh`](run_scriptmanager.sh) | Worker script running `samtools index`, `scriptmanager expand-bed`, `tag-pileup`, and `bgzip`/`tabix` |
