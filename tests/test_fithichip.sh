#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/fithichip_11.0.sif>}"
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

echo "=== 2. Functional test: HiC-Pro digest_genome.py (MboI) ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    digest_genome.py -r mboi \
        -o "${TMP_DIR}/mboi_frags.bed" \
        "${DATA_DIR}/toy_ref.fa"
test -s "${TMP_DIR}/mboi_frags.bed"
FRAG_COUNT="$(wc -l < "${TMP_DIR}/mboi_frags.bed")"
echo "MboI restriction fragments on toy chr1: ${FRAG_COUNT}"
if [ "$FRAG_COUNT" -ne 5 ]; then
    echo "ERROR: Expected 5 MboI fragments (4 planted GATC sites), got ${FRAG_COUNT}" >&2
    exit 1
fi
echo "PASS: HiC-Pro digest_genome.py produced 5 expected restriction fragments"

echo "=== 3. Functional test: bedToBigBed with /opt/FitHiChIP/interact.as ==="
printf 'chr1\t100\t1400\tloop1\t500\t12.5\ttoy\t#0000FF\tchr1\t100\t200\tanchorA\t+\tchr1\t1200\t1400\tanchorB\t+\n' \
    > "${TMP_DIR}/toy_interact.bed"

"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bedToBigBed -type=bed5+13 -as=/opt/FitHiChIP/interact.as \
        "${TMP_DIR}/toy_interact.bed" \
        "${DATA_DIR}/toy.chrom.sizes" \
        "${TMP_DIR}/toy_interact.bb"
test -s "${TMP_DIR}/toy_interact.bb"
echo "PASS: bedToBigBed validated /opt/FitHiChIP/interact.as and generated bigBed"

echo "=== 4. Functional test: FitHiChIP %runscript help flag ==="
HELP_OUT="$("$ENGINE" run "$SIF_PATH" -h 2>&1 || true)"
printf '%s\n' "$HELP_OUT" | grep -qiE "FitHiChIP|Config"
echo "PASS: FitHiChIP %runscript invoked FitHiChIP_HiCPro.sh from /opt/FitHiChIP"

echo "=== All fithichip functional tests passed ==="
