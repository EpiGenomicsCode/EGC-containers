#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/ucsc_kent_toolkit_1.0.sif>}"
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

echo "=== 2. Functional test: faToTwoBit -> twoBitInfo -> twoBitToFa ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        faToTwoBit '${DATA_DIR}/toy_ref.fa' '${TMP_DIR}/toy_ref.2bit'
        twoBitInfo '${TMP_DIR}/toy_ref.2bit' '${TMP_DIR}/toy_ref.sizes'
        twoBitToFa -seq=chr1 -start=300 -end=304 '${TMP_DIR}/toy_ref.2bit' '${TMP_DIR}/gatc.fa'
    "
CHR1_LEN="$(awk '$1 == "chr1" {print $2}' "${TMP_DIR}/toy_ref.sizes")"
SEQ_SITE="$(awk '!/^>/ {printf "%s", $0}' "${TMP_DIR}/gatc.fa")"
[ "$CHR1_LEN" -eq 2400 ]
[ "$SEQ_SITE" = "GATC" ]
echo "PASS: 2bit archive round-trip verified (chr1=2400 bp, chr1:300-304=GATC)"

echo "=== 3. Functional test: bedSort -> bedClip -> bedToBigBed -> bigBedToBed ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        bedSort '${DATA_DIR}/peaks_a.bed' '${TMP_DIR}/sorted.bed'
        bedClip '${TMP_DIR}/sorted.bed' '${DATA_DIR}/toy.chrom.sizes' '${TMP_DIR}/clipped.bed'
        bedToBigBed '${TMP_DIR}/clipped.bed' '${DATA_DIR}/toy.chrom.sizes' '${TMP_DIR}/peaks.bb'
        bigBedInfo '${TMP_DIR}/peaks.bb' > '${TMP_DIR}/bb.info'
        bigBedToBed '${TMP_DIR}/peaks.bb' '${TMP_DIR}/roundtrip.bed'
    "
diff -u "${TMP_DIR}/clipped.bed" "${TMP_DIR}/roundtrip.bed"
grep -q "itemCount: 4" "${TMP_DIR}/bb.info"
echo "PASS: bedToBigBed / bigBedInfo / bigBedToBed round-trip verified"

echo "=== 4. Functional test: bedGraphToBigWig -> bigWigAverageOverBed -> bigWigToBedGraph ==="
cat << 'EOF' > "${TMP_DIR}/toy.bedgraph"
chr1	100	200	1.5
chr1	500	700	4
chr1	1200	1400	2.5
EOF

"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        bedGraphToBigWig '${TMP_DIR}/toy.bedgraph' '${DATA_DIR}/toy.chrom.sizes' '${TMP_DIR}/toy.bw'
        bigWigInfo '${TMP_DIR}/toy.bw' > '${TMP_DIR}/bw.info'
        bigWigAverageOverBed '${TMP_DIR}/toy.bw' '${TMP_DIR}/clipped.bed' '${TMP_DIR}/avg.tab'
        bigWigToBedGraph '${TMP_DIR}/toy.bw' '${TMP_DIR}/roundtrip.bedgraph'
    "
diff -u "${TMP_DIR}/toy.bedgraph" "${TMP_DIR}/roundtrip.bedgraph"
test "$(wc -l < "${TMP_DIR}/avg.tab")" -eq 4
echo "PASS: bigWig conversion, bigWigAverageOverBed, and bedGraph round-trip verified"

echo "=== 5. Functional test: liftOver with +100 bp chain ==="
printf 'chain 1000 chr1 2000 + 0 2000 chr1_shifted 2100 + 100 2100 1\n2000\n\n' \
    > "${TMP_DIR}/shift100.chain"

"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    liftOver \
        "${DATA_DIR}/peaks_a.bed" \
        "${TMP_DIR}/shift100.chain" \
        "${TMP_DIR}/lifted.bed" \
        "${TMP_DIR}/unmapped.bed"
grep -q '^chr1_shifted	200	300	peakA1' "${TMP_DIR}/lifted.bed"
test ! -s "${TMP_DIR}/unmapped.bed"
echo "PASS: liftOver shifted all 4 peaks cleanly onto chr1_shifted"

echo "=== All ucsc_kent_toolkit functional tests passed ==="
