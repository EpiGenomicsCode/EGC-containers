#!/bin/bash -l
#SBATCH --job-name=egc_meme_mpi
#SBATCH --cluster=ub-hpc
#SBATCH --partition=general-compute
#SBATCH --qos=general-compute
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=16G
#SBATCH --time=06:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euo pipefail

# --- User configuration (edit for your group/sample) ---
GROUP="your_group"
PROJECT_DIR="/projects/academic/${GROUP}"
SIF="${PROJECT_DIR}/containers/meme_5.5.8_mpi.sif"

INPUT_FA="${PROJECT_DIR}/results/peaks/top_peaks.fa"
OUT_DIR="${PROJECT_DIR}/results/meme_out"

# --- UB CCR Apptainer environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
mkdir -p "${OUT_DIR}"

# meme_5.5.8_mpi.sif preconfigures OMPI_MCA_rmaps_base_oversubscribe=1,
# OMPI_MCA_plm=^slurm, and OMPI_MCA_ras=^slurm so intra-node OpenMPI
# scales cleanly across --cpus-per-task without querying host srun.
NPROCS="${SLURM_CPUS_PER_TASK:-8}"

apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    meme "${INPUT_FA}" \
        -dna \
        -revcomp \
        -mod zoops \
        -nmotifs 5 \
        -minw 6 \
        -maxw 20 \
        -p "${NPROCS}" \
        -oc "${OUT_DIR}"
