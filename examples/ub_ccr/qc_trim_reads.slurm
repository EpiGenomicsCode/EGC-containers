#!/bin/bash -l
#SBATCH --job-name=egc_qc_trim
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
SIF="${PROJECT_DIR}/containers/qc_trim_toolkit_1.0.sif"

R1="${PROJECT_DIR}/data/sample1_R1.fastq.gz"
R2="${PROJECT_DIR}/data/sample1_R2.fastq.gz"
OUT_DIR="${PROJECT_DIR}/results/qc_trim/sample1"
SAMPLE="sample1"

# --- UB CCR Apptainer environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
mkdir -p "${OUT_DIR}/fastqc_raw" "${OUT_DIR}/trimmed" "${OUT_DIR}/fastqc_trimmed" "${OUT_DIR}/multiqc"

THREADS="${SLURM_CPUS_PER_TASK:-8}"

# --- Run FastQC (raw) -> fastp (paired trimming) -> FastQC (trimmed) -> MultiQC ---
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    bash -c "
        set -euo pipefail
        fastqc -t ${THREADS} -o '${OUT_DIR}/fastqc_raw' '${R1}' '${R2}'

        fastp \
            -i '${R1}' \
            -I '${R2}' \
            -o '${OUT_DIR}/trimmed/${SAMPLE}_R1.trimmed.fastq.gz' \
            -O '${OUT_DIR}/trimmed/${SAMPLE}_R2.trimmed.fastq.gz' \
            --detect_adapter_for_pe \
            -w ${THREADS} \
            -j '${OUT_DIR}/trimmed/${SAMPLE}_fastp.json' \
            -h '${OUT_DIR}/trimmed/${SAMPLE}_fastp.html'

        fastqc -t ${THREADS} -o '${OUT_DIR}/fastqc_trimmed' \
            '${OUT_DIR}/trimmed/${SAMPLE}_R1.trimmed.fastq.gz' \
            '${OUT_DIR}/trimmed/${SAMPLE}_R2.trimmed.fastq.gz'

        multiqc '${OUT_DIR}' -o '${OUT_DIR}/multiqc' --force
    "
