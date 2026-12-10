#!/bin/bash -l
#SBATCH --job-name=egc_rnaseq_quant
#SBATCH --cluster=ub-hpc
#SBATCH --partition=general-compute
#SBATCH --qos=general-compute
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=48G
#SBATCH --time=04:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euo pipefail

# --- User configuration (edit for your group/sample) ---
GROUP="your_group"
PROJECT_DIR="/projects/academic/${GROUP}"
SIF="${PROJECT_DIR}/containers/rnaseq_toolkit_1.0.sif"

STAR_INDEX="${PROJECT_DIR}/genomes/hg38/star_index"
SALMON_INDEX="${PROJECT_DIR}/genomes/hg38/salmon_index"
GTF="${PROJECT_DIR}/genomes/hg38/gencode.gtf"
R1="${PROJECT_DIR}/data/rna_sample1_R1.fastq.gz"
R2="${PROJECT_DIR}/data/rna_sample1_R2.fastq.gz"
OUT_DIR="${PROJECT_DIR}/results/rna_sample1"
SAMPLE="rna_sample1"

# --- UB CCR Apptainer environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
mkdir -p "${OUT_DIR}"

THREADS="${SLURM_CPUS_PER_TASK:-8}"

# --- Run STAR + samtools index + featureCounts + Salmon quant ---
# Note: STAR --outTmpDir must not pre-exist before STAR runs.
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    bash -c "
        set -euo pipefail
        rm -rf '${SLURMTMPDIR}/star_tmp'
        STAR \
            --runThreadN ${THREADS} \
            --genomeDir '${STAR_INDEX}' \
            --readFilesIn '${R1}' '${R2}' \
            --readFilesCommand zcat \
            --outSAMtype BAM SortedByCoordinate \
            --outTmpDir '${SLURMTMPDIR}/star_tmp' \
            --outFileNamePrefix '${OUT_DIR}/${SAMPLE}_'

        BAM='${OUT_DIR}/${SAMPLE}_Aligned.sortedByCoord.out.bam'
        samtools index -@ ${THREADS} \"\${BAM}\"

        featureCounts \
            -T ${THREADS} \
            -p \
            -t exon \
            -g gene_id \
            -a '${GTF}' \
            -o '${OUT_DIR}/${SAMPLE}_featureCounts.txt' \
            \"\${BAM}\"

        salmon quant \
            -i '${SALMON_INDEX}' \
            -l A \
            -1 '${R1}' \
            -2 '${R2}' \
            -p ${THREADS} \
            -o '${OUT_DIR}/salmon_quant'
    "
