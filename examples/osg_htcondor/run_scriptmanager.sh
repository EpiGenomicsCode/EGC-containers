#!/usr/bin/env bash
set -euo pipefail

# Worker script executed INSIDE scriptmanager_samtools_1.3.sif on an OSG / HTCondor slot.
# Usage: run_scriptmanager.sh <sample_name> <input.bam> <anchor.bed> [window_bp]

SAMPLE="${1:?Usage: $0 <sample_name> <input.bam> <anchor.bed> [window_bp]}"
BAM="${2:?Missing input BAM}"
ANCHOR_BED="${3:?Missing anchor BED}"
WINDOW_BP="${4:-1000}"

export JAVA_OPTS="${JAVA_OPTS:--Xmx6g}"
THREADS="${OMP_NUM_THREADS:-2}"

if [ ! -f "${BAM}.bai" ]; then
    samtools index -@ "${THREADS}" "${BAM}"
fi

scriptmanager coordinate-manipulation expand-bed \
    -c "${WINDOW_BP}" \
    "${ANCHOR_BED}" \
    -o "${SAMPLE}_${WINDOW_BP}bp.bed"

scriptmanager read-analysis tag-pileup \
    --read1 \
    --cpu "${THREADS}" \
    "${SAMPLE}_${WINDOW_BP}bp.bed" \
    "${BAM}" \
    -o "${SAMPLE}_composite.out" \
    -M "${SAMPLE}_matrix"

bgzip -c "${SAMPLE}_${WINDOW_BP}bp.bed" > "${SAMPLE}_${WINDOW_BP}bp.bed.gz"
tabix -p bed "${SAMPLE}_${WINDOW_BP}bp.bed.gz"
