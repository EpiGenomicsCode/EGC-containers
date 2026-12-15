#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/diff_omics_r_1.0.sif>}"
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

echo "=== 2. Functional test: tximport + DESeq2 (apeglm) + edgeR + ggplot2 PNG ==="
cat << 'RSCRIPT' > "${TMP_DIR}/test_de.R"
suppressPackageStartupMessages({
    library(tximport)
    library(DESeq2)
    library(edgeR)
    library(ggplot2)
})

args <- commandArgs(trailingOnly = TRUE)
out_dir <- args[1]
set.seed(42)

n_tx <- 200
tx_ids <- sprintf("tx_%03d", seq_len(n_tx))
samples <- c("ctrl_1", "ctrl_2", "ctrl_3", "trt_1", "trt_2", "trt_3")
condition <- factor(c("control", "control", "control", "treated", "treated", "treated"),
                    levels = c("control", "treated"))

quant_files <- setNames(file.path(out_dir, paste0(samples, "_quant.sf")), samples)

for (i in seq_along(samples)) {
    is_trt <- condition[i] == "treated"
    means <- rep(200, n_tx)
    means[1:20] <- if (is_trt) 800 else 100
    counts <- rpois(n_tx, lambda = means)
    tpm <- (counts / sum(counts)) * 1e6
    df <- data.frame(
        Name = tx_ids,
        Length = rep(1000, n_tx),
        EffectiveLength = rep(850, n_tx),
        TPM = tpm,
        NumReads = as.numeric(counts)
    )
    write.table(df, quant_files[i], sep = "\t", quote = FALSE, row.names = FALSE)
}

txi <- tximport(quant_files, type = "salmon", txOut = TRUE)
coldata <- data.frame(condition = condition, row.names = samples)

dds <- DESeqDataSetFromTximport(txi, colData = coldata, design = ~ condition)
dds <- suppressMessages(DESeq(dds, quiet = TRUE))
res <- results(dds, name = "condition_treated_vs_control")
res_shrunk <- suppressMessages(
    lfcShrink(dds, coef = "condition_treated_vs_control", type = "apeglm", quiet = TRUE)
)

stopifnot(!is.na(res["tx_001", "padj"]))
stopifnot(res["tx_001", "padj"] < 0.05)
stopifnot(res_shrunk["tx_001", "log2FoldChange"] > 1.0)

write.table(as.data.frame(res_shrunk), file.path(out_dir, "deseq2_results.tsv"),
            sep = "\t", quote = FALSE)

# Also verify edgeR QL workflow on the same count matrix
y <- DGEList(counts = round(txi$counts), group = condition)
y <- calcNormFactors(y)
design <- model.matrix(~ condition)
y <- estimateDisp(y, design)
fit <- glmQLFit(y, design)
qlf <- glmQLFTest(fit, coef = 2)
edger_top <- topTags(qlf, n = 25)$table
stopifnot("tx_001" %in% rownames(edger_top))
stopifnot(edger_top["tx_001", "FDR"] < 0.05)

# Render headless volcano PNG via Cairo
vol_df <- as.data.frame(res_shrunk)
vol_df$neg_log10_p <- -log10(pmax(vol_df$padj, 1e-300))
p <- ggplot(vol_df, aes(x = log2FoldChange, y = neg_log10_p)) +
    geom_point(alpha = 0.7) +
    theme_minimal() +
    labs(title = "Toy DE Volcano", x = "log2FoldChange (apeglm)", y = "-log10(padj)")
ggsave(file.path(out_dir, "volcano.png"), plot = p, width = 5, height = 4, dpi = 120)
cat("PASS: DESeq2 (apeglm), edgeR, tximport, and ggplot2 PNG succeeded\n")
RSCRIPT

"$ENGINE" exec --bind "${TMP_DIR}" "$SIF_PATH" \
    Rscript "${TMP_DIR}/test_de.R" "${TMP_DIR}"

test -s "${TMP_DIR}/deseq2_results.tsv"
test -s "${TMP_DIR}/volcano.png"
python3 -c '
with open("'"${TMP_DIR}/volcano.png"'", "rb") as fh:
    assert fh.read(8) == b"\x89PNG\r\n\x1a\n", "volcano.png is not a valid PNG"
'
echo "PASS: Verified DESeq2 results TSV and valid PNG volcano plot"

echo "=== 3. Functional test: rtracklayer + GenomicFeatures + ChIPseeker peak annotation ==="
"$ENGINE" exec --bind "${DATA_DIR},${TMP_DIR}" "$SIF_PATH" \
    Rscript -e '
        suppressPackageStartupMessages({
            library(rtracklayer)
            library(GenomicFeatures)
            library(ChIPseeker)
        })
        peaks <- import("'"${DATA_DIR}/peaks_a.bed"'")
        txdb <- suppressWarnings(makeTxDbFromGFF("'"${DATA_DIR}/toy.gtf"'", format = "gtf"))
        anno <- annotatePeak(peaks, TxDb = txdb, tssRegion = c(-200, 200), verbose = FALSE)
        df <- as.data.frame(anno)
        stopifnot(nrow(df) == 4)
        stopifnot(all(!is.na(df$annotation)))
        write.table(df, "'"${TMP_DIR}/peaks_annotated.tsv"'", sep = "\t", quote = FALSE, row.names = FALSE)
        cat("PASS: Annotated", nrow(df), "peaks cleanly via ChIPseeker + GenomicFeatures\n")
    '
test -s "${TMP_DIR}/peaks_annotated.tsv"

echo "=== All diff_omics_r functional tests passed ==="
