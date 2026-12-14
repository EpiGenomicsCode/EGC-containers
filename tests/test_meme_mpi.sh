#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/meme_5.5.8_mpi.sif>}"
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

echo "=== 2. Functional test: MEME parallel motif discovery (-p 2 via OpenMPI) ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    meme -p 2 "${DATA_DIR}/toy_motifs.fa" \
        -dna \
        -oc "${TMP_DIR}/meme_mpi_out" \
        -nmotifs 1 \
        -minw 8 \
        -maxw 12 \
        -mod oops
test -s "${TMP_DIR}/meme_mpi_out/meme.txt"
test -s "${TMP_DIR}/meme_mpi_out/meme.html"
grep -q "MOTIF" "${TMP_DIR}/meme_mpi_out/meme.txt"
echo "PASS: Parallel MEME (-p 2) discovered motif cleanly under OpenMPI"

echo "=== 3. Functional test: ceqlogo EPS->PNG rendering (Ghostscript/ImageMagick policy) ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    ceqlogo -i "${TMP_DIR}/meme_mpi_out/meme.txt" -m 1 -f PNG -o "${TMP_DIR}/logo1.png"
test -s "${TMP_DIR}/logo1.png"
python3 -c '
with open("'"${TMP_DIR}/logo1.png"'", "rb") as fh:
    assert fh.read(8) == b"\x89PNG\r\n\x1a\n", "logo1.png is not a valid PNG"
'
echo "PASS: ceqlogo rendered valid PNG logo"

echo "=== 4. Functional test: FIMO motif scanning ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    fimo --oc "${TMP_DIR}/fimo_out" \
        "${TMP_DIR}/meme_mpi_out/meme.txt" \
        "${DATA_DIR}/toy_motifs.fa"
test -s "${TMP_DIR}/fimo_out/fimo.tsv"
FIMO_HITS="$(awk 'NR > 1 && !/^#/ && NF >= 9 {c++} END {print c+0}' "${TMP_DIR}/fimo_out/fimo.tsv")"
echo "FIMO motif hits: ${FIMO_HITS}"
if [ "$FIMO_HITS" -lt 6 ]; then
    echo "ERROR: Expected >= 6 FIMO hits, got ${FIMO_HITS}" >&2
    exit 1
fi
echo "PASS: FIMO scanned toy sequences and recovered planted motif"

echo "=== All meme_mpi functional tests passed ==="
