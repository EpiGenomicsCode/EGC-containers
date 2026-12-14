# MEME Suite 5.5.8 Apptainer / Singularity Containers

Two portable container recipes for [MEME Suite](https://meme-suite.org/) **v5.5.8**, providing all MEME command-line tools (`meme`, `meme-chip`, `fimo`, `streme`, `tomtom`, etc.) plus Ghostscript and ImageMagick for motif logo rendering:

1. **[`meme_5.5.8.def`](meme_5.5.8.def)** — Standard Bioconda build (single-core `meme`, fast build).
2. **[`meme_5.5.8_mpi.def`](meme_5.5.8_mpi.def)** — Source build linked against Ubuntu 22.04 OpenMPI for multi-core parallel `meme -p <N>` / `meme-chip -meme-p <N>` execution.

---

## Container Metadata

- **Definition files:** [`meme_5.5.8.def`](meme_5.5.8.def), [`meme_5.5.8_mpi.def`](meme_5.5.8_mpi.def)
- **Output images:** `meme_5.5.8.sif`, `meme_5.5.8_mpi.sif`
- **GHCR URIs:**
  - Single-core: `oras://ghcr.io/epigenomicscode/egc-containers/meme:5.5.8`
  - Parallel OpenMPI: `oras://ghcr.io/epigenomicscode/egc-containers/meme_mpi:5.5.8`
- **Base images:**
  - `meme_5.5.8.def`: `mambaorg/micromamba:2.3.0-debian12-slim` (strict `conda-forge` + `bioconda`)
  - `meme_5.5.8_mpi.def`: 2-stage `ubuntu:22.04` (OpenMPI 4.1.2 source build; compilers stripped from runtime stage)
- **Pinned software:** `meme=5.5.8` (plus system OpenMPI in `meme_5.5.8_mpi.def`)
- **Install locations:**
  - Micromamba image (`meme_5.5.8.def`): `/opt/conda/bin`
  - Source MPI image (`meme_5.5.8_mpi.def`): MEME binaries in `/opt/meme/bin`, Perl/Python in `/opt/conda/bin`

---

## Pulling Pre-Built Containers (GHCR)

```bash
# Standard single-core MEME Suite
apptainer pull meme_5.5.8.sif oras://ghcr.io/epigenomicscode/egc-containers/meme:5.5.8

# Parallel OpenMPI MEME Suite
apptainer pull meme_5.5.8_mpi.sif oras://ghcr.io/epigenomicscode/egc-containers/meme_mpi:5.5.8
```

---

## Building & Testing

```bash
# Standard micromamba build
apptainer build meme_5.5.8.sif meme_5.5.8.def
apptainer test meme_5.5.8.sif
apptainer exec meme_5.5.8.sif cat /opt/egc-manifest.txt

# Multi-core OpenMPI source build
apptainer build meme_5.5.8_mpi.sif meme_5.5.8_mpi.def
apptainer test meme_5.5.8_mpi.sif
apptainer exec meme_5.5.8_mpi.sif cat /opt/egc-manifest.txt
```

---

## Usage Examples

### Standard Single-Core Tools (`meme_5.5.8.sif`)
```bash
apptainer exec meme_5.5.8.sif meme input.fa -dna -oc meme_out
apptainer exec meme_5.5.8.sif meme-chip input.fa -oc memechip_out
apptainer exec meme_5.5.8.sif fimo motifs.meme sequences.fa
```

### Multi-Core Parallel Execution (`meme_5.5.8_mpi.sif`)
```bash
# Parallel MEME (4 MPI processes)
apptainer exec meme_5.5.8_mpi.sif meme input.fa -dna -oc meme_out -p 4

# Parallel MEME-ChIP (4 MPI processes for MEME step)
apptainer exec meme_5.5.8_mpi.sif meme-chip input.fa -oc memechip_out -meme-p 4
```

- **OpenMPI & Slurm configuration:** `meme_5.5.8_mpi.sif` preconfigures `OMPI_MCA_rmaps_base_oversubscribe=1`, `OMPI_MCA_plm=^slurm`, and `OMPI_MCA_ras=^slurm`, allowing `-p <N>` and `-meme-p <N>` to scale cleanly across `--cpus-per-task` on local workstations and Slurm compute nodes without querying host `srun`.
- **Custom OpenMPI `mpirun` flags:** If you need to forward explicit flags to `mpirun` (e.g., on older builds), pass them **quoted** inside `-p` / `-meme-p`:
  ```bash
  apptainer exec meme_5.5.8_mpi.sif meme input.fa -dna -oc meme_out -p "4 --oversubscribe"
  ```
