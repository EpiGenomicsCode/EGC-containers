#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/qc_trim_toolkit_1.0.sif>}"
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

echo "=== 2. Functional test: pigz compression ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    bash -euo pipefail -c "
        pigz -c '${DATA_DIR}/toy_R1.fq' > '${TMP_DIR}/toy_R1.fq.gz'
        pigz -c '${DATA_DIR}/toy_R2.fq' > '${TMP_DIR}/toy_R2.fq.gz'
    "
test -s "${TMP_DIR}/toy_R1.fq.gz"
test -s "${TMP_DIR}/toy_R2.fq.gz"
echo "PASS: pigz compressed paired FASTQs"

echo "=== 3. Functional test: FastQC ==="
mkdir -p "${TMP_DIR}/fastqc_out"
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    fastqc -t 2 -o "${TMP_DIR}/fastqc_out" \
        "${TMP_DIR}/toy_R1.fq.gz" "${TMP_DIR}/toy_R2.fq.gz"
test -s "${TMP_DIR}/fastqc_out/toy_R1_fastqc.zip"
test -s "${TMP_DIR}/fastqc_out/toy_R2_fastqc.zip"
echo "PASS: FastQC generated reports for R1 and R2"

echo "=== 4. Functional test: Cutadapt adapter trimming ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    cutadapt \
        -a AGATCGGAAGAGCACACGTCTGAACTCCAGTCA \
        -A AGATCGGAAGAGCACACGTCTGAACTCCAGTCA \
        -m 20 \
        -o "${TMP_DIR}/cut_R1.fq.gz" \
        -p "${TMP_DIR}/cut_R2.fq.gz" \
        "${TMP_DIR}/toy_R1.fq.gz" \
        "${TMP_DIR}/toy_R2.fq.gz" \
    > "${TMP_DIR}/cutadapt.log"
test -s "${TMP_DIR}/cut_R1.fq.gz"
grep -q "Read 1 with adapter:" "${TMP_DIR}/cutadapt.log"
echo "PASS: Cutadapt trimmed TruSeq adapters"

echo "=== 5. Functional test: fastp paired-end QC & trimming ==="
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    fastp \
        -i "${TMP_DIR}/toy_R1.fq.gz" \
        -I "${TMP_DIR}/toy_R2.fq.gz" \
        -o "${TMP_DIR}/fastp_R1.fq.gz" \
        -O "${TMP_DIR}/fastp_R2.fq.gz" \
        --detect_adapter_for_pe \
        -j "${TMP_DIR}/fastp.json" \
        -h "${TMP_DIR}/fastp.html"
test -s "${TMP_DIR}/fastp_R1.fq.gz"
test -s "${TMP_DIR}/fastp.json"
echo "PASS: fastp produced trimmed FASTQs and JSON/HTML reports"

echo "=== 6. Functional test: Trim Galore ==="
mkdir -p "${TMP_DIR}/tg_out"
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    trim_galore --paired --illumina \
        -o "${TMP_DIR}/tg_out" \
        "${TMP_DIR}/toy_R1.fq.gz" "${TMP_DIR}/toy_R2.fq.gz"
test -s "${TMP_DIR}/tg_out/toy_R1_val_1.fq.gz"
test -s "${TMP_DIR}/tg_out/toy_R2_val_2.fq.gz"
echo "PASS: Trim Galore produced validated paired reads"

echo "=== 7. Functional test: MultiQC report aggregation ==="
mkdir -p "${TMP_DIR}/multiqc_out"
"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    multiqc "${TMP_DIR}" -o "${TMP_DIR}/multiqc_out" --no-ansi
test -s "${TMP_DIR}/multiqc_out/multiqc_report.html"
echo "PASS: MultiQC aggregated FastQC/cutadapt/fastp/Trim Galore outputs"

echo "=== All qc_trim_toolkit functional tests passed ==="
