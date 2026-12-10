# MEME Suite 5.5.8 Singularity Container

This repository contains two Singularity/Apptainer definition files for building a portable container with the [MEME Suite](http://meme-suite.org/) **v5.5.8**, installed either via [Bioconda](https://bioconda.github.io/) or building directly from source.

The container includes all MEME command-line tools (e.g., `meme`, `meme-chip`, `fimo`) in the system `PATH`.

---

## Notes
- **Pinned version:** MEME Suite v5.5.8
- **Locations:**
  - Bioconda image (`meme-suite_5.5.8.def`): binaries in `/opt/conda/envs/meme/bin` and symlinked into `/usr/local/bin`
  - Source MPI image (`meme-suite_5.5.8_MPI.def`): MEME binaries in `/opt/meme/bin`, Perl/Python in `/opt/conda/bin`
- **Source:** Building with source is required for multi-core MEME support (MPI)

---

## Building the Container

### Prerequisites
- Singularity CE ≥ 3.6 **or** Apptainer ≥ 1.1
- Internet access for downloading Miniconda and Bioconda packages

### Build Command
```
singularity build meme-suite_5.5.8.sif meme-suite_5.5.8.def
```

##### If MPI support is needed
```
singularity build meme-suite_5.5.8_MPI.sif meme-suite_5.5.8_MPI.def
```

### Run command

Example command to run MEME
```
singularity exec meme-suite_5.5.8.sif meme
```

Example command to run MEME-ChIP
```
singularity exec meme-suite_5.5.8.sif meme-chip
```

Example command to run FIMO
```
singularity exec meme-suite_5.5.8.sif fimo
```

Example command to run MEME with multi-core (e.g., 4) support
```
singularity exec meme-suite_5.5.8_MPI.sif meme input.fa -dna -oc meme_out -p 4
```

Example command to run MEME-ChIP with multi-core MEME support
```
singularity exec meme-suite_5.5.8_MPI.sif meme-chip input.fa -oc memechip_out -meme-p 4
```
- The MPI container preconfigures OpenMPI oversubscription (`OMPI_MCA_rmaps_base_oversubscribe=1`) and disables SLURM launcher/allocator probing inside the container (`OMPI_MCA_plm=^slurm`, `OMPI_MCA_ras=^slurm`), so `-p <N>` / `-meme-p <N>` works directly on both local machines and SLURM nodes without needing extra flags.
- If you need to pass explicit OpenMPI `mpirun` flags (such as `--oversubscribe`) on an older build, pass them **quoted** inside `-p` / `-meme-p` so MEME forwards them to `mpirun`:
```
singularity exec meme-suite_5.5.8_MPI.sif meme input.fa -dna -oc meme_out -p "4 --oversubscribe"
```
