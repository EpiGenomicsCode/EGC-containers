#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/bedtools_2.31.1.sif>}"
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

echo "=== 2. Functional test: bedtools intersect (via exec) ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bedtools intersect \
        -a "${DATA_DIR}/peaks_a.bed" \
        -b "${DATA_DIR}/peaks_b.bed" \
    > "${TMP_DIR}/intersect.bed"

cat << 'EOF' > "${TMP_DIR}/expected_intersect.bed"
chr1	150	200	peakA1	10	+
chr1	180	220	peakA2	20	+
chr1	600	700	peakA3	30	-
EOF

diff -u "${TMP_DIR}/expected_intersect.bed" "${TMP_DIR}/intersect.bed"
echo "PASS: bedtools intersect matched expected 3 overlap intervals"

echo "=== 3. Functional test: bedtools merge (via %runscript) ==="
"$ENGINE" run --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    merge -i "${DATA_DIR}/peaks_a.bed" \
    > "${TMP_DIR}/merged.bed"

cat << 'EOF' > "${TMP_DIR}/expected_merged.bed"
chr1	100	250
chr1	500	700
chr1	1200	1400
EOF

diff -u "${TMP_DIR}/expected_merged.bed" "${TMP_DIR}/merged.bed"
echo "PASS: bedtools merge via %runscript matched expected 3 intervals"

echo "=== 4. Functional test: bedtools genomecov (-bg) ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bedtools genomecov \
        -i "${DATA_DIR}/peaks_a.bed" \
        -g "${DATA_DIR}/toy.chrom.sizes" \
        -bg \
    > "${TMP_DIR}/cov.bedgraph"

cat << 'EOF' > "${TMP_DIR}/expected_cov.bedgraph"
chr1	100	180	1
chr1	180	200	2
chr1	200	250	1
chr1	500	700	1
chr1	1200	1400	1
EOF

diff -u "${TMP_DIR}/expected_cov.bedgraph" "${TMP_DIR}/cov.bedgraph"
echo "PASS: bedtools genomecov matched expected bedGraph output"

echo "=== All bedtools functional tests passed ==="
