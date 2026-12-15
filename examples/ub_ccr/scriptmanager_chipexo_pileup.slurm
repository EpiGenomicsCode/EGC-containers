#!/bin/bash -l
#SBATCH --job-name=egc_scriptmanager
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

# --- User configuration (edit for your group/sample) ---
GROUP="your_group"
PROJECT_DIR="/projects/academic/${GROUP}"
SIF="${PROJECT_DIR}/containers/scriptmanager_samtools_1.3.sif"

BAM="${PROJECT_DIR}/results/sample1/sample1.dedup.bam"
ANCHOR_BED="${PROJECT_DIR}/annotations/motif_centers.bed"
OUT_DIR="${PROJECT_DIR}/results/scriptmanager/sample1"
SAMPLE="sample1"
WINDOW_BP=1000

# --- UB CCR Apptainer & JVM environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
export JAVA_OPTS="-Xmx12g"
mkdir -p "${OUT_DIR}"

THREADS="${SLURM_CPUS_PER_TASK:-4}"

# --- Index BAM (if needed), expand BED windows, compute 5' Read 1 tag pileup, and bgzip/tabix ---
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    bash -c "
        set -euo pipefail
        if [ ! -f '${BAM}.bai' ]; then
            samtools index -@ ${THREADS} '${BAM}'
        fi

        scriptmanager coordinate-manipulation expand-bed \
            -c ${WINDOW_BP} \
            '${ANCHOR_BED}' \
            -o '${OUT_DIR}/${SAMPLE}_${WINDOW_BP}bp.bed'

        scriptmanager read-analysis tag-pileup \
            --read1 \
            --cpu ${THREADS} \
            '${OUT_DIR}/${SAMPLE}_${WINDOW_BP}bp.bed' \
            '${BAM}' \
            -o '${OUT_DIR}/${SAMPLE}_composite.out' \
            -M '${OUT_DIR}/${SAMPLE}_matrix'

        bgzip -c '${OUT_DIR}/${SAMPLE}_${WINDOW_BP}bp.bed' > '${OUT_DIR}/${SAMPLE}_${WINDOW_BP}bp.bed.gz'
        tabix -p bed '${OUT_DIR}/${SAMPLE}_${WINDOW_BP}bp.bed.gz'
    "
