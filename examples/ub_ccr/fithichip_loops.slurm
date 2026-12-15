#!/bin/bash -l
#SBATCH --job-name=egc_fithichip
#SBATCH --cluster=ub-hpc
#SBATCH --partition=general-compute
#SBATCH --qos=general-compute
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=8
#SBATCH --mem=64G
#SBATCH --time=12:00:00
#SBATCH --output=%x_%j.out
#SBATCH --error=%x_%j.err

set -euo pipefail

# --- User configuration (edit for your group/sample) ---
# Note: FitHiChIP exhibits a sharp initial RAM spike (>50 GB on hg38) before memory drops;
# keep --mem>=64G for mammalian genomes.
GROUP="your_group"
PROJECT_DIR="/projects/academic/${GROUP}"
SIF="${PROJECT_DIR}/containers/fithichip_11.0.sif"

VALID_PAIRS="${PROJECT_DIR}/data/hichip/sample1.allValidPairs.gz"
PEAK_FILE="${PROJECT_DIR}/data/hichip/sample1_peaks.narrowPeak"
CHR_SIZES="${PROJECT_DIR}/genomes/hg38/hg38.chrom.sizes"
OUT_DIR="${PROJECT_DIR}/results/fithichip/sample1"
PREFIX="sample1"

# --- UB CCR Apptainer environment setup ---
export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
export APPTAINER_TMPDIR="${SLURMTMPDIR}"
mkdir -p "${OUT_DIR}"

# --- Generate FitHiChIP config with strictly ABSOLUTE paths ---
# FitHiChIP_HiCPro.sh executes from /opt/FitHiChIP inside the read-only container,
# so all paths inside the config file MUST be absolute host paths bound via --bind.
CONFIG_FILE="${OUT_DIR}/${PREFIX}_fithichip.config"
cat << EOF > "${CONFIG_FILE}"
ValidPairs=${VALID_PAIRS}
PeakFile=${PEAK_FILE}
OutDir=${OUT_DIR}
ChrSizeFile=${CHR_SIZES}
IntType=3
BINSIZE=5000
LowDistThr=20000
UppDistThr=2000000
UseP2PBackgrnd=1
BiasType=1
MergeInt=1
QVALUE=0.01
PREFIX=${PREFIX}
OverWrite=1
EOF

# --- Run FitHiChIP via %runscript (automatically resolves config path and cd's to /opt/FitHiChIP) ---
apptainer run \
    --bind "${PROJECT_DIR},${SLURMTMPDIR}" \
    "${SIF}" \
    "${CONFIG_FILE}"
