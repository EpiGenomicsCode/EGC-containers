#!/bin/bash -l
#SBATCH --job-name=egc_deeptools_bw
#SBATCH --cluster=ub-hpc
#SBATCH --partition=general-compute
#SBATCH --qos=general-compute
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=16G
#SBATCH --time=02:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euo pipefail

# --- User configuration (edit for your group/sample) ---
GROUP="your_group"
PROJECT_DIR="/projects/academic/${GROUP}"
SIF="${PROJECT_DIR}/containers/deeptools_3.5.6.sif"

INPUT_BAM="${PROJECT_DIR}/results/sample1/sample1.dedup.bam"
OUT_DIR="${PROJECT_DIR}/results/sample1/bigwig"
SAMPLE="sample1"

# --- UB CCR Apptainer environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
mkdir -p "${OUT_DIR}"

THREADS="${SLURM_CPUS_PER_TASK:-8}"

# Stage indexed BAM to fast node-local scratch ($SLURMTMPDIR)
cp "${INPUT_BAM}" "${INPUT_BAM}.bai" "${SLURMTMPDIR}/"
LOCAL_BAM="${SLURMTMPDIR}/$(basename "${INPUT_BAM}")"

# Generate stranded 5' Read 1 bigWig tracks (e.g., ChIP-exo, PRO-cap)
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    bamCoverage \
        -p "${THREADS}" \
        -b "${LOCAL_BAM}" \
        -o "${OUT_DIR}/${SAMPLE}_forward.bw" \
        --outFileFormat bigwig \
        --binSize 1 \
        --minMappingQuality 1 \
        --samFlagInclude 64 \
        --samFlagExclude 16 \
        --Offset 1 \
        --smoothLength 10 \
        --normalizeUsing CPM

apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    bamCoverage \
        -p "${THREADS}" \
        -b "${LOCAL_BAM}" \
        -o "${OUT_DIR}/${SAMPLE}_reverse.bw" \
        --outFileFormat bigwig \
        --binSize 1 \
        --minMappingQuality 1 \
        --samFlagInclude 80 \
        --Offset 1 \
        --smoothLength 10 \
        --normalizeUsing CPM
