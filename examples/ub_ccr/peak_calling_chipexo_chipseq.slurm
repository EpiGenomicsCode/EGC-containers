#!/bin/bash -l
#SBATCH --job-name=egc_peak_calling
#SBATCH --cluster=ub-hpc
#SBATCH --partition=general-compute
#SBATCH --qos=general-compute
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=06:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euo pipefail

# --- User configuration (edit for your group/sample) ---
GROUP="your_group"
PROJECT_DIR="/projects/academic/${GROUP}"
SIF="${PROJECT_DIR}/containers/peak_calling_toolkit_1.0.sif"

REP1_BAM="${PROJECT_DIR}/results/chipexo/rep1.dedup.bam"
REP2_BAM="${PROJECT_DIR}/results/chipexo/rep2.dedup.bam"
CTRL_BAM="${PROJECT_DIR}/results/chipexo/ctrl.dedup.bam"
CHROM_SIZES="${PROJECT_DIR}/genomes/hg38/hg38.chrom.sizes"
GENOME_SEQ_DIR="${PROJECT_DIR}/genomes/hg38/chroms"
OUT_DIR="${PROJECT_DIR}/results/chipexo/peaks"
SAMPLE="sample1"

# --- UB CCR Apptainer environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
export NUMBA_CACHE_DIR="${SLURMTMPDIR}/numba_cache"
mkdir -p "${OUT_DIR}/genetrack" "${OUT_DIR}/chexmix" "${OUT_DIR}/macs3" "${NUMBA_CACHE_DIR}"

THREADS="${SLURM_CPUS_PER_TASK:-8}"

# Stage indexed BAMs to fast node-local scratch ($SLURMTMPDIR)
for bam in "${REP1_BAM}" "${REP2_BAM}" "${CTRL_BAM}"; do
    cp "${bam}" "${bam}.bai" "${SLURMTMPDIR}/"
done
LOCAL_REP1="${SLURMTMPDIR}/$(basename "${REP1_BAM}")"
LOCAL_REP2="${SLURMTMPDIR}/$(basename "${REP2_BAM}")"
LOCAL_CTRL="${SLURMTMPDIR}/$(basename "${CTRL_BAM}")"

# 1. EGC-genetrack end-to-end ChIP-exo peak calling + CWPair + RepMatch
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    egc-genetrack pipeline \
        -o "${OUT_DIR}/genetrack" \
        -s 5 -e 20 -F 1 \
        --cwpair-max-qvalue 0.05 \
        --repmatch-distance 50 \
        "${LOCAL_REP1}" "${LOCAL_REP2}"

# 2. EGC-chexmix ChIP-exo binding event & motif-subtype discovery (uses bundled MEME 5.5.8)
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    chexmix -Xmx24G \
        --threads "${THREADS}" \
        --geninfo "${CHROM_SIZES}" \
        --seq "${GENOME_SEQ_DIR}" \
        --expt "${LOCAL_REP1}" \
        --ctrl "${LOCAL_CTRL}" \
        --format BAM \
        --out "${OUT_DIR}/chexmix/${SAMPLE}"

# 3. MACS3 paired-end peak calling (ChIP-seq / ATAC-seq)
apptainer exec \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    macs3 callpeak \
        -t "${LOCAL_REP1}" \
        -c "${LOCAL_CTRL}" \
        -f BAMPE \
        -g hs \
        -q 0.05 \
        --outdir "${OUT_DIR}/macs3" \
        -n "${SAMPLE}"
