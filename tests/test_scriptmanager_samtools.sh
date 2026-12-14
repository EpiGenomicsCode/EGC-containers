#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/scriptmanager_samtools_1.3.sif>}"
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

echo "=== 2. Functional test: ScriptManager expand-bed (headless CLI) ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    scriptmanager coordinate-manipulation expand-bed \
        -c 100 \
        -o "${TMP_DIR}/expanded.bed" \
        "${DATA_DIR}/peaks_a.bed"
test -s "${TMP_DIR}/expanded.bed"
EXP_LINES="$(wc -l < "${TMP_DIR}/expanded.bed")"
if [ "$EXP_LINES" -ne 4 ]; then
    echo "ERROR: Expected 4 expanded BED intervals, got ${EXP_LINES}" >&2
    exit 1
fi
echo "PASS: ScriptManager expand-bed produced 4 expanded intervals"

echo "=== 3. Functional test: HTSlib bgzip + tabix ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        bgzip -c '${DATA_DIR}/peaks_a.bed' > '${TMP_DIR}/peaks_a.bed.gz'
        tabix -p bed '${TMP_DIR}/peaks_a.bed.gz'
        tabix '${TMP_DIR}/peaks_a.bed.gz' chr1:150-250 > '${TMP_DIR}/tabix_out.bed'
    "
TABIX_HITS="$(wc -l < "${TMP_DIR}/tabix_out.bed")"
if [ "$TABIX_HITS" -ne 2 ]; then
    echo "ERROR: Expected 2 tabix hits in chr1:150-250, got ${TABIX_HITS}" >&2
    exit 1
fi
echo "PASS: bgzip and tabix query returned expected 2 intervals"

echo "=== 4. Functional test: samtools faidx + view/sort/index/idxstats ==="
cp "${DATA_DIR}/toy_ref.fa" "${TMP_DIR}/toy_ref.fa"
cat << 'EOF' > "${TMP_DIR}/toy.sam"
@HD	VN:1.6	SO:unsorted
@SQ	SN:chr1	LN:2400
read1	0	chr1	101	60	20M	*	0	0	ACGTACGTACGTACGTACGT	IIIIIIIIIIIIIIIIIIII
read2	0	chr1	501	60	20M	*	0	0	TGCATGCATGCATGCATGCA	IIIIIIIIIIIIIIIIIIII
EOF

"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        samtools faidx '${TMP_DIR}/toy_ref.fa'
        samtools view -bS '${TMP_DIR}/toy.sam' | samtools sort -o '${TMP_DIR}/toy.bam' -
        samtools index '${TMP_DIR}/toy.bam'
        samtools idxstats '${TMP_DIR}/toy.bam' > '${TMP_DIR}/idxstats.txt'
    "
FA_LEN="$(awk '$1 == "chr1" {print $2}' "${TMP_DIR}/toy_ref.fa.fai")"
BAM_MAPPED="$(awk '$1 == "chr1" {print $3}' "${TMP_DIR}/idxstats.txt")"
[ "$FA_LEN" -eq 2400 ]
[ "$BAM_MAPPED" -eq 2 ]
echo "PASS: samtools faidx (2400 bp) and BAM sort/index/idxstats (2 reads) verified"

echo "=== All scriptmanager_samtools functional tests passed ==="
