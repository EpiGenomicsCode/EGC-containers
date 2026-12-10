#!/bin/bash -l
#SBATCH --job-name=egc_align_dedup
#SBATCH --cluster=ub-hpc
#SBATCH --partition=general-compute
#SBATCH --qos=general-compute
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=04:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euo pipefail

# --- User configuration (edit for your group/sample) ---
GROUP="your_group"
PROJECT_DIR="/projects/academic/${GROUP}"
SIF="${PROJECT_DIR}/containers/aligner_toolkit_1.1.sif"

REF_FA="${PROJECT_DIR}/genomes/hg38/hg38.fa"
R1="${PROJECT_DIR}/data/sample1_R1.fastq.gz"
R2="${PROJECT_DIR}/data/sample1_R2.fastq.gz"
OUT_DIR="${PROJECT_DIR}/results/sample1"
SAMPLE="sample1"

# --- UB CCR Apptainer environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
mkdir -p "${OUT_DIR}" "${SLURMTMPDIR}/tmp"

THREADS="${SLURM_CPUS_PER_TASK:-8}"
SORT_THREADS=4

# --- Run BWA-MEM -> samtools sort -> Picard MarkDuplicates ---
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    bash -c "
        set -euo pipefail
        bwa mem -t ${THREADS} '${REF_FA}' '${R1}' '${R2}' \
            | samtools sort -@ ${SORT_THREADS} -T '${SLURMTMPDIR}/sort' -o '${SLURMTMPDIR}/${SAMPLE}.sorted.bam' -
        samtools index -@ ${SORT_THREADS} '${SLURMTMPDIR}/${SAMPLE}.sorted.bam'

        picard -Xmx24g MarkDuplicates \
            I='${SLURMTMPDIR}/${SAMPLE}.sorted.bam' \
            O='${OUT_DIR}/${SAMPLE}.dedup.bam' \
            M='${OUT_DIR}/${SAMPLE}.dedup_metrics.txt' \
            TMP_DIR='${SLURMTMPDIR}/tmp' \
            CREATE_INDEX=true \
            VALIDATION_STRINGENCY=SILENT
    "
