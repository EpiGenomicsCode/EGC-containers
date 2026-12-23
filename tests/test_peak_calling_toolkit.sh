#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/peak_calling_toolkit_1.0.sif>}"
if [ ! -f "$SIF_PATH" ]; then
    echo "ERROR: Container image not found: $SIF_PATH" >&2
    exit 1
fi

ENGINE="${CONTAINER_ENGINE:-$(command -v apptainer || command -v singularity || true)}"
if [ -z "$ENGINE" ]; then
    echo "ERROR: Neither apptainer nor singularity found in PATH" >&2
    exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "=== 1. Container %test ==="
"$ENGINE" test "$SIF_PATH"

echo "=== 2. Generate synthetic paired-end ChIP-exo/ChIP-seq toy BAMs (50 kb chr1) ==="
printf 'chr1\t50000\n' > "${TMP_DIR}/toy50k.chrom.sizes"

cat << 'PYGEN' > "${TMP_DIR}/make_toy_bams.py"
import os
import random
import sys
import pysam

out_dir = sys.argv[1]
header = {
    "HD": {"VN": "1.6", "SO": "coordinate"},
    "SQ": [{"SN": "chr1", "LN": 50000}],
}
read_len = 36
seq = "ACGTACGTACGTACGTACGTACGTACGTACGTACGT"
qual = pysam.qualitystring_to_array("I" * read_len)


def add_pair(records, name, r1_start, r1_reverse, r2_start, r2_reverse):
    r1 = pysam.AlignedSegment()
    r1.query_name = name
    r1.query_sequence = seq
    r1.query_qualities = qual
    r1.reference_id = 0
    r1.reference_start = r1_start
    r1.mapping_quality = 60
    r1.cigar = ((0, read_len),)
    r1.next_reference_id = 0
    r1.next_reference_start = r2_start
    r1.flag = (0x1 | 0x2 | 0x40 | (0x10 if r1_reverse else 0x20))

    r2 = pysam.AlignedSegment()
    r2.query_name = name
    r2.query_sequence = seq
    r2.query_qualities = qual
    r2.reference_id = 0
    r2.reference_start = r2_start
    r2.mapping_quality = 60
    r2.cigar = ((0, read_len),)
    r2.next_reference_id = 0
    r2.next_reference_start = r1_start
    r2.flag = (0x1 | 0x2 | 0x80 | (0x10 if r2_reverse else 0x20))

    frag_start = min(r1_start, r2_start)
    frag_end = max(r1_start, r2_start) + read_len
    tlen = frag_end - frag_start
    if r1_start <= r2_start:
        r1.template_length = tlen
        r2.template_length = -tlen
    else:
        r1.template_length = -tlen
        r2.template_length = tlen

    records.append(r1)
    records.append(r2)


def write_bam(path, peaks, seed, bg_step=400):
    rng = random.Random(seed)
    records = []
    idx = 0

    # Two sharp ChIP-exo-like peaks with Watson R1 5' at peak-15 and Crick R1 5' at peak+15
    # Varied paired-end fragment lengths (75..145 bp) keep fragments unique under duplicate filters
    for peak in peaks:
        for _ in range(40):
            idx += 1
            j = max(-8, min(8, int(round(rng.gauss(0, 3)))))
            frag_len = rng.randint(75, 145)
            # Forward Read 1 (5' end = peak - 15 + j), Reverse Read 2 downstream
            r1_s = peak - 15 + j
            r2_s = r1_s + frag_len - read_len
            add_pair(records, f"pk_f_{idx}", r1_s, False, r2_s, True)

        for _ in range(40):
            idx += 1
            j = max(-8, min(8, int(round(rng.gauss(0, 3)))))
            frag_len = rng.randint(75, 145)
            # Reverse Read 1 (5' end = r1_s + read_len - 1 = peak + 15 + j), Forward Read 2 upstream
            r1_s = peak + 15 + j - (read_len - 1)
            r2_s = r1_s - (frag_len - read_len)
            add_pair(records, f"pk_r_{idx}", r1_s, True, r2_s, False)

    # Uniform sparse paired-end background across 50 kb chr1
    for pos in range(400, 49400, bg_step):
        idx += 1
        frag_len = rng.randint(85, 130)
        offset = frag_len - read_len
        if idx % 2 == 0:
            add_pair(records, f"bg_f_{idx}", pos, False, pos + offset, True)
        else:
            add_pair(records, f"bg_r_{idx}", pos + offset, True, pos, False)

    records.sort(key=lambda r: (r.reference_id, r.reference_start, r.query_name))
    with pysam.AlignmentFile(path, "wb", header=header) as out_bam:
        for rec in records:
            out_bam.write(rec)


write_bam(os.path.join(out_dir, "rep1.bam"), peaks=[10000, 35000], seed=101, bg_step=400)
write_bam(os.path.join(out_dir, "rep2.bam"), peaks=[10000, 35000], seed=202, bg_step=400)
write_bam(os.path.join(out_dir, "ctrl.bam"), peaks=[], seed=303, bg_step=200)
print("Generated rep1.bam, rep2.bam, ctrl.bam")
PYGEN

"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" bash -c "
    set -euo pipefail
    python3 '${TMP_DIR}/make_toy_bams.py' '${TMP_DIR}'
    for name in rep1 rep2 ctrl; do
        samtools index '${TMP_DIR}/'\${name}.bam
    done
    samtools sort -n -o '${TMP_DIR}/rep1.ns.bam' '${TMP_DIR}/rep1.bam'
    samtools sort -n -o '${TMP_DIR}/ctrl.ns.bam' '${TMP_DIR}/ctrl.bam'
    samtools view -h '${TMP_DIR}/rep1.bam' > '${TMP_DIR}/rep1.sam'
"
test -s "${TMP_DIR}/rep1.bam.bai"
test -s "${TMP_DIR}/rep1.ns.bam"
test -s "${TMP_DIR}/rep1.sam"

echo "=== 3. Functional test: EGC-genetrack pipeline (Numba + CWPair + RepMatch) ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    egc-genetrack pipeline \
        -o "${TMP_DIR}/gt_out" \
        -s 5 -e 20 -F 1 \
        --cwpair-max-qvalue 0.05 \
        --repmatch-distance 50 \
        --no-plots \
        "${TMP_DIR}/rep1.bam" "${TMP_DIR}/rep2.bam"

SUMMARY_GFF="$(find "${TMP_DIR}/gt_out" -type f -name '*summary*.gff' | head -n 1 || true)"
if [ -z "$SUMMARY_GFF" ]; then
    SUMMARY_GFF="$(find "${TMP_DIR}/gt_out" -type f -name '*.gff' | head -n 1 || true)"
fi
test -n "$SUMMARY_GFF"
test -s "$SUMMARY_GFF"
GT_PEAKS="$(grep -cv '^#' "$SUMMARY_GFF" || true)"
if [ "$GT_PEAKS" -lt 2 ]; then
    echo "ERROR: Expected >= 2 EGC-genetrack consensus peaks in ${SUMMARY_GFF}, got ${GT_PEAKS}" >&2
    cat "$SUMMARY_GFF" >&2
    exit 1
fi
echo "PASS: EGC-genetrack pipeline called ${GT_PEAKS} consensus peaks (${SUMMARY_GFF})"

echo "=== 4. Functional test: EGC-chexmix (Java wrapper + BAM peak calling) ==="
mkdir -p "${TMP_DIR}/cm_dir"
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" bash -c "
    set -euo pipefail
    JAVA_OPTS='-Xmx2g' chexmix \
        --geninfo '${TMP_DIR}/toy50k.chrom.sizes' \
        --expt '${TMP_DIR}/rep1.bam' \
        --ctrl '${TMP_DIR}/ctrl.bam' \
        --format BAM \
        --scalewin 1000 \
        --nomotifs \
        --noclustering \
        --round 1 \
        --fixedalpha 5 \
        --out '${TMP_DIR}/cm_dir/cm'
"
CM_EVENTS="$(find "${TMP_DIR}/cm_dir" -type f -name '*.events' | head -n 1 || true)"
test -n "$CM_EVENTS"
test -s "$CM_EVENTS"
echo "PASS: EGC-chexmix wrote events file (${CM_EVENTS})"

echo "=== 5. Functional test: MACS2 & MACS3 callpeak ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    macs2 callpeak \
        -t "${TMP_DIR}/rep1.bam" -c "${TMP_DIR}/ctrl.bam" \
        -f BAMPE -g 50000 -q 0.05 \
        --outdir "${TMP_DIR}/macs2_out" -n toy
test -s "${TMP_DIR}/macs2_out/toy_peaks.narrowPeak"
MACS2_N="$(wc -l < "${TMP_DIR}/macs2_out/toy_peaks.narrowPeak")"
echo "PASS: MACS2 called ${MACS2_N} narrow peaks"

"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    macs3 callpeak \
        -t "${TMP_DIR}/rep1.bam" -c "${TMP_DIR}/ctrl.bam" \
        -f BAMPE -g 50000 -q 0.05 \
        --outdir "${TMP_DIR}/macs3_out" -n toy
test -s "${TMP_DIR}/macs3_out/toy_peaks.narrowPeak"
MACS3_N="$(wc -l < "${TMP_DIR}/macs3_out/toy_peaks.narrowPeak")"
echo "PASS: MACS3 called ${MACS3_N} narrow peaks"

echo "=== 6. Functional test: Genrich, SEACR, GoPeaks, epic2, HOMER ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    Genrich \
        -t "${TMP_DIR}/rep1.ns.bam" -c "${TMP_DIR}/ctrl.ns.bam" \
        -o "${TMP_DIR}/genrich.narrowPeak" -j -p 0.05
test -s "${TMP_DIR}/genrich.narrowPeak"
echo "PASS: Genrich called $(wc -l < "${TMP_DIR}/genrich.narrowPeak") peaks"

"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" bash -c "
    set -euo pipefail
    bedtools genomecov -ibam '${TMP_DIR}/rep1.bam' -bg > '${TMP_DIR}/rep1.bg'
    seacr '${TMP_DIR}/rep1.bg' 0.05 non stringent '${TMP_DIR}/seacr'
"
test -s "${TMP_DIR}/seacr.stringent.bed"
echo "PASS: SEACR called $(wc -l < "${TMP_DIR}/seacr.stringent.bed") regions"

"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    gopeaks \
        -b "${TMP_DIR}/rep1.bam" -c "${TMP_DIR}/ctrl.bam" \
        -o "${TMP_DIR}/gp"
GP_BED="$(find "${TMP_DIR}" -maxdepth 1 -type f -name 'gp*.bed' | head -n 1 || true)"
test -n "$GP_BED"
test -s "$GP_BED"
echo "PASS: GoPeaks called $(wc -l < "$GP_BED") peaks (${GP_BED})"

"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    epic2 \
        -t "${TMP_DIR}/rep1.bam" -c "${TMP_DIR}/ctrl.bam" \
        --chromsizes "${TMP_DIR}/toy50k.chrom.sizes" \
        --effective-genome-fraction 0.9 \
        --guess-bampe \
        --bin-size 200 \
        -o "${TMP_DIR}/epic2.bed"
test -s "${TMP_DIR}/epic2.bed"
echo "PASS: epic2 wrote $(grep -cv '^#' "${TMP_DIR}/epic2.bed" || true) enriched islands"

"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" bash -c "
    set -euo pipefail
    makeTagDirectory '${TMP_DIR}/homer_tags' '${TMP_DIR}/rep1.sam' -format sam
    findPeaks '${TMP_DIR}/homer_tags' -style factor -gsize 50000 -o '${TMP_DIR}/homer_peaks.txt'
"
test -s "${TMP_DIR}/homer_peaks.txt"
HOMER_N="$(grep -cv '^#' "${TMP_DIR}/homer_peaks.txt" || true)"
if [ "$HOMER_N" -lt 1 ]; then
    echo "ERROR: Expected >= 1 HOMER peak in homer_peaks.txt" >&2
    cat "${TMP_DIR}/homer_peaks.txt" >&2
    exit 1
fi
echo "PASS: HOMER called ${HOMER_N} peaks"

echo "=== All peak_calling_toolkit functional tests passed ==="
