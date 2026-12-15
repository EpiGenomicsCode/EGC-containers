#!/bin/bash -l
#SBATCH --job-name=egc_diff_omics_r
#SBATCH --cluster=ub-hpc
#SBATCH --partition=general-compute
#SBATCH --qos=general-compute
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=02:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euo pipefail

# --- User configuration (edit for your group/project) ---
GROUP="your_group"
PROJECT_DIR="/projects/academic/${GROUP}"
SIF="${PROJECT_DIR}/containers/diff_omics_r_1.0.sif"

ANALYSIS_SCRIPT="${PROJECT_DIR}/scripts/run_deseq2.R"
SAMPLE_SHEET="${PROJECT_DIR}/metadata/samples.tsv"
TX2GENE="${PROJECT_DIR}/genomes/hg38/tx2gene.tsv"
OUT_DIR="${PROJECT_DIR}/results/deseq2"

# --- UB CCR Apptainer environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
mkdir -p "${OUT_DIR}"

THREADS="${SLURM_CPUS_PER_TASK:-4}"

# --- Run host-isolated Rscript batch differential expression analysis ---
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    Rscript "${ANALYSIS_SCRIPT}" \
        --samples "${SAMPLE_SHEET}" \
        --tx2gene "${TX2GENE}" \
        --threads "${THREADS}" \
        --out "${OUT_DIR}"
