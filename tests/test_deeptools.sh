#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/deeptools_3.5.6.sif>}"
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

echo "=== 2. Generate synthetic indexed BAM via container pysam ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" python3 - << PY
import pysam

bam_path = "${TMP_DIR}/toy.bam"
header = {"HD": {"VN": "1.6", "SO": "coordinate"}, "SQ": [{"LN": 2000, "SN": "chr1"}]}
positions = (
    list(range(100, 210, 5))
    + list(range(500, 660, 8))
    + list(range(1200, 1360, 8))
)

with pysam.AlignmentFile(bam_path, "wb", header=header) as out:
    for idx, pos in enumerate(positions, 1):
        a = pysam.AlignedSegment()
        a.query_name = f"read_{idx:03d}"
        a.query_sequence = "A" * 50
        a.flag = 0
        a.reference_id = 0
        a.reference_start = pos
        a.mapping_quality = 60
        a.cigar = ((0, 50),)
        a.query_qualities = pysam.qualitystring_to_array("I" * 50)
        out.write(a)

pysam.index(bam_path)
PY
test -s "${TMP_DIR}/toy.bam.bai"
echo "PASS: Created and indexed synthetic toy.bam"

echo "=== 3. Functional test: bamCoverage ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    bamCoverage \
        -b "${TMP_DIR}/toy.bam" \
        -o "${TMP_DIR}/cov.bw" \
        --binSize 10 \
        --normalizeUsing CPM
test -s "${TMP_DIR}/cov.bw"
echo "PASS: bamCoverage produced non-empty bigWig"

echo "=== 4. Functional test: computeMatrix scale-regions ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    computeMatrix scale-regions \
        -S "${TMP_DIR}/cov.bw" \
        -R "${DATA_DIR}/peaks_a.bed" \
        -b 50 -a 50 \
        --regionBodyLength 100 \
        --binSize 10 \
        -o "${TMP_DIR}/matrix.gz"
test -s "${TMP_DIR}/matrix.gz"
echo "PASS: computeMatrix produced matrix.gz"

echo "=== 5. Functional test: plotProfile (PNG output) ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    plotProfile \
        -m "${TMP_DIR}/matrix.gz" \
        -out "${TMP_DIR}/profile.png"
test -s "${TMP_DIR}/profile.png"
python3 -c '
with open("'"${TMP_DIR}/profile.png"'", "rb") as fh:
    assert fh.read(8) == b"\x89PNG\r\n\x1a\n", "Not a valid PNG file"
'
echo "PASS: plotProfile rendered valid PNG image"

echo "=== All deeptools functional tests passed ==="
