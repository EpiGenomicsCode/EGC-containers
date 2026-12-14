#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/aligner_toolkit_1.1.sif>}"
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

cp "${DATA_DIR}/toy_ref.fa" "${TMP_DIR}/toy_ref.fa"

echo "=== 2. Functional test: BWA index + mem + samtools sort/index ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        bwa index '${TMP_DIR}/toy_ref.fa'
        bwa mem -R '@RG\tID:toy\tSM:toy\tPL:ILLUMINA' \
            '${TMP_DIR}/toy_ref.fa' '${DATA_DIR}/toy_R1.fq' '${DATA_DIR}/toy_R2.fq' \
            | samtools sort -o '${TMP_DIR}/bwa.bam' -
        samtools index '${TMP_DIR}/bwa.bam'
        samtools flagstat '${TMP_DIR}/bwa.bam' > '${TMP_DIR}/bwa.flagstat'
    "
test -s "${TMP_DIR}/bwa.bam.bai"
BWA_MAPPED="$("$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" samtools view -c -F 4 "${TMP_DIR}/bwa.bam")"
echo "BWA mapped reads: ${BWA_MAPPED}"
if [ "$BWA_MAPPED" -lt 20 ]; then
    echo "ERROR: Expected >= 20 BWA mapped reads, got ${BWA_MAPPED}" >&2
    exit 1
fi
echo "PASS: BWA + samtools sort/index succeeded"

echo "=== 3. Functional test: Picard MarkDuplicates ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    picard MarkDuplicates \
        -I "${TMP_DIR}/bwa.bam" \
        -O "${TMP_DIR}/dedup.bam" \
        -M "${TMP_DIR}/dup_metrics.txt" \
        --TMP_DIR "${TMP_DIR}"
test -s "${TMP_DIR}/dedup.bam"
test -s "${TMP_DIR}/dup_metrics.txt"
echo "PASS: Picard MarkDuplicates produced BAM and metrics"

echo "=== 4. Functional test: Bowtie2 + minimap2 ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        bowtie2-build --quiet '${TMP_DIR}/toy_ref.fa' '${TMP_DIR}/bt2_idx'
        bowtie2 -x '${TMP_DIR}/bt2_idx' -1 '${DATA_DIR}/toy_R1.fq' -2 '${DATA_DIR}/toy_R2.fq' \
            -S '${TMP_DIR}/bt2.sam'
        minimap2 -ax sr '${TMP_DIR}/toy_ref.fa' '${DATA_DIR}/toy_R1.fq' '${DATA_DIR}/toy_R2.fq' \
            > '${TMP_DIR}/mm2.sam'
    "
BT2_MAPPED="$(awk '!/^@/ && $3 == "chr1" {c++} END {print c+0}' "${TMP_DIR}/bt2.sam")"
MM2_MAPPED="$(awk '!/^@/ && $3 == "chr1" {c++} END {print c+0}' "${TMP_DIR}/mm2.sam")"
echo "Bowtie2 mapped: ${BT2_MAPPED}, minimap2 mapped: ${MM2_MAPPED}"
[ "$BT2_MAPPED" -ge 20 ]
[ "$MM2_MAPPED" -ge 20 ]
echo "PASS: Bowtie2 and minimap2 aligned reads cleanly"

echo "=== 5. Functional test: STAR genomeGenerate + align ==="
mkdir -p "${TMP_DIR}/star_idx" "${TMP_DIR}/star_out"
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        STAR --runThreadN 2 --runMode genomeGenerate \
            --genomeDir '${TMP_DIR}/star_idx' \
            --genomeFastaFiles '${TMP_DIR}/toy_ref.fa' \
            --genomeSAindexNbases 4
        STAR --runThreadN 2 \
            --genomeDir '${TMP_DIR}/star_idx' \
            --readFilesIn '${DATA_DIR}/toy_R1.fq' '${DATA_DIR}/toy_R2.fq' \
            --alignIntronMax 500 \
            --outSAMtype BAM SortedByCoordinate \
            --outFileNamePrefix '${TMP_DIR}/star_out/'
    "
STAR_MAPPED="$("$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    samtools view -c -F 4 "${TMP_DIR}/star_out/Aligned.sortedByCoord.out.bam")"
echo "STAR mapped reads: ${STAR_MAPPED}"
[ "$STAR_MAPPED" -ge 20 ]
echo "PASS: STAR indexed and aligned reads cleanly"

echo "=== 6. Functional test: HTSlib (bgzip/tabix) + pigz ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        bgzip -c '${DATA_DIR}/peaks_a.bed' > '${TMP_DIR}/peaks_a.bed.gz'
        tabix -p bed '${TMP_DIR}/peaks_a.bed.gz'
        tabix '${TMP_DIR}/peaks_a.bed.gz' chr1:150-250 > '${TMP_DIR}/tabix_hit.bed'
        pigz -c '${DATA_DIR}/peaks_a.bed' | pigz -dc > '${TMP_DIR}/pigz_roundtrip.bed'
    "
test "$(wc -l < "${TMP_DIR}/tabix_hit.bed")" -eq 2
diff -u "${DATA_DIR}/peaks_a.bed" "${TMP_DIR}/pigz_roundtrip.bed"
echo "PASS: bgzip, tabix, and pigz verified"

echo "=== All aligner_toolkit functional tests passed ==="
