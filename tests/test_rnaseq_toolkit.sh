#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/rnaseq_toolkit_1.0.sif>}"
if [ ! -f "$SIF_PATH" ]; then
    echo "ERROR: Container image not found: $SIF_PATH" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${SCRIPT_DIR}/data"

ENGINE="${CONTAINER_ENGINE:-$(command -v apptainer || command -v singularity || true)}"
if [ -z "$ENGINE" ]; then
    echo "ERROR: Neither apptainer nor singularity found in PATH" >&2
    exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "=== 1. Container %test ==="
"$ENGINE" test "$SIF_PATH"

echo "=== 2. Functional test: STAR genomeGenerate + align + samtools index ==="
mkdir -p "${TMP_DIR}/star_idx" "${TMP_DIR}/star_out"
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        STAR --runThreadN 2 --runMode genomeGenerate \
            --genomeDir '${TMP_DIR}/star_idx' \
            --genomeFastaFiles '${DATA_DIR}/toy_ref.fa' \
            --sjdbGTFfile '${DATA_DIR}/toy.gtf' \
            --sjdbOverhang 74 \
            --genomeSAindexNbases 4
        STAR --runThreadN 2 \
            --genomeDir '${TMP_DIR}/star_idx' \
            --readFilesIn '${DATA_DIR}/toy_R1.fq' '${DATA_DIR}/toy_R2.fq' \
            --alignIntronMax 500 \
            --outSAMtype BAM SortedByCoordinate \
            --outFileNamePrefix '${TMP_DIR}/star_out/'
        samtools index '${TMP_DIR}/star_out/Aligned.sortedByCoord.out.bam'
    "
test -s "${TMP_DIR}/star_out/Aligned.sortedByCoord.out.bam.bai"
echo "PASS: STAR + samtools index succeeded"

echo "=== 3. Functional test: featureCounts ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    featureCounts -p --countReadPairs \
        -a "${DATA_DIR}/toy.gtf" \
        -o "${TMP_DIR}/fc_counts.txt" \
        "${TMP_DIR}/star_out/Aligned.sortedByCoord.out.bam"
FC_G1="$(awk '$1 == "gene1" {print $7}' "${TMP_DIR}/fc_counts.txt")"
FC_G2="$(awk '$1 == "gene2" {print $7}' "${TMP_DIR}/fc_counts.txt")"
echo "featureCounts: gene1=${FC_G1}, gene2=${FC_G2}"
[ "${FC_G1:-0}" -gt 0 ]
[ "${FC_G2:-0}" -gt 0 ]
echo "PASS: featureCounts quantified both genes"

echo "=== 4. Functional test: htseq-count ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    htseq-count -f bam -r pos -s no \
        "${TMP_DIR}/star_out/Aligned.sortedByCoord.out.bam" \
        "${DATA_DIR}/toy.gtf" \
    > "${TMP_DIR}/htseq_counts.txt"
HT_G1="$(awk '$1 == "gene1" {print $2}' "${TMP_DIR}/htseq_counts.txt")"
HT_G2="$(awk '$1 == "gene2" {print $2}' "${TMP_DIR}/htseq_counts.txt")"
echo "htseq-count: gene1=${HT_G1}, gene2=${HT_G2}"
[ "${HT_G1:-0}" -gt 0 ]
[ "${HT_G2:-0}" -gt 0 ]
echo "PASS: htseq-count quantified both genes"

echo "=== 5. Functional test: Salmon index + quant ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        salmon index -t '${DATA_DIR}/toy_transcripts.fa' -i '${TMP_DIR}/salmon_idx' -k 21
        salmon quant -i '${TMP_DIR}/salmon_idx' -l A \
            -1 '${DATA_DIR}/toy_R1.fq' -2 '${DATA_DIR}/toy_R2.fq' \
            --minAssignedFrags 1 \
            -o '${TMP_DIR}/salmon_out'
    "
test -s "${TMP_DIR}/salmon_out/quant.sf"
SALMON_NZ="$(awk 'NR > 1 && $5 + 0 > 0 {c++} END {print c+0}' "${TMP_DIR}/salmon_out/quant.sf")"
echo "Salmon transcripts with NumReads > 0: ${SALMON_NZ}"
[ "$SALMON_NZ" -eq 2 ]
echo "PASS: Salmon quantified both transcripts"

echo "=== 6. Functional test: Kallisto index + quant ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        kallisto index -i '${TMP_DIR}/kallisto.idx' -k 21 '${DATA_DIR}/toy_transcripts.fa'
        kallisto quant -i '${TMP_DIR}/kallisto.idx' -o '${TMP_DIR}/kallisto_out' \
            '${DATA_DIR}/toy_R1.fq' '${DATA_DIR}/toy_R2.fq'
    "
test -s "${TMP_DIR}/kallisto_out/abundance.tsv"
KALLISTO_NZ="$(awk 'NR > 1 && $4 + 0 > 0 {c++} END {print c+0}' "${TMP_DIR}/kallisto_out/abundance.tsv")"
echo "Kallisto transcripts with est_counts > 0: ${KALLISTO_NZ}"
[ "$KALLISTO_NZ" -eq 2 ]
echo "PASS: Kallisto quantified both transcripts"

echo "=== All rnaseq_toolkit functional tests passed ==="
