#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/bowtie2_2.5.4.sif>}"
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

echo "=== 2. Functional test: bowtie2-build ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bowtie2-build --quiet \
        "${DATA_DIR}/toy_ref.fa" \
        "${TMP_DIR}/toy_idx"

test -s "${TMP_DIR}/toy_idx.1.bt2"
echo "PASS: bowtie2-build created index files"

echo "=== 3. Functional test: bowtie2 paired-end alignment (via %runscript) ==="
"$ENGINE" run --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    -x "${TMP_DIR}/toy_idx" \
    -1 "${DATA_DIR}/toy_R1.fq" \
    -2 "${DATA_DIR}/toy_R2.fq" \
    -S "${TMP_DIR}/aligned.sam"

MAPPED="$(awk '!/^@/ && $3 == "chr1" {c++} END {print c+0}' "${TMP_DIR}/aligned.sam")"
echo "Mapped alignments on chr1: ${MAPPED}"
if [ "$MAPPED" -lt 20 ]; then
    echo "ERROR: Expected >= 20 mapped alignments on chr1, got ${MAPPED}" >&2
    exit 1
fi
echo "PASS: bowtie2 aligned toy paired-end reads cleanly"

echo "=== All bowtie2 functional tests passed ==="
