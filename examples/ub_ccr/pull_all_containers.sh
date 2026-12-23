#!/usr/bin/env bash
set -euo pipefail

# Pull all 13 version-pinned EGC-containers .sif images from GHCR into a shared directory.
# Usage (on an HPC compute node or interactive job):
#   bash pull_all_containers.sh [--force|-f] [destination_dir]
#   bash pull_all_containers.sh /projects/academic/<your_group>/containers
#   bash pull_all_containers.sh --force /projects/academic/<your_group>/containers

FORCE=0
DEST_DIR="."

while [ $# -gt 0 ]; do
    case "$1" in
        -f|--force)
            FORCE=1
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [--force|-f] [destination_dir]"
            exit 0
            ;;
        *)
            DEST_DIR="$1"
            shift
            ;;
    esac
done

case "${PULL_FLAGS:-}" in
    *--force*|*-F*)
        FORCE=1
        ;;
esac

REGISTRY="${GHCR_REGISTRY:-oras://ghcr.io/epigenomicscode/egc-containers}"

ENGINE="${CONTAINER_ENGINE:-$(command -v apptainer || command -v singularity || true)}"
if [ -z "$ENGINE" ]; then
    echo "ERROR: Neither apptainer nor singularity found in PATH" >&2
    exit 1
fi

# Redirect Apptainer cache to node-local scratch when running under Slurm (e.g., UB CCR)
if [ -n "${SLURMTMPDIR:-}" ]; then
    export APPTAINER_CACHEDIR="${SLURMTMPDIR}"
    export APPTAINER_TMPDIR="${SLURMTMPDIR}"
fi

mkdir -p "$DEST_DIR"

CONTAINERS=(
    "aligner_toolkit_1.1.sif|aligner_toolkit:1.1"
    "bedtools_2.31.1.sif|bedtools:2.31.1"
    "bowtie2_2.5.4.sif|bowtie2:2.5.4"
    "deeptools_3.5.6.sif|deeptools:3.5.6"
    "diff_omics_r_1.0.sif|diff_omics_r:1.0"
    "fithichip_11.0.sif|fithichip:11.0"
    "meme_5.5.8.sif|meme:5.5.8"
    "meme_5.5.8_mpi.sif|meme_mpi:5.5.8"
    "peak_calling_toolkit_1.0.sif|peak_calling_toolkit:1.0"
    "qc_trim_toolkit_1.0.sif|qc_trim_toolkit:1.0"
    "rnaseq_toolkit_1.0.sif|rnaseq_toolkit:1.0"
    "scriptmanager_samtools_1.3.sif|scriptmanager_samtools:1.3"
    "ucsc_kent_toolkit_1.0.sif|ucsc_kent_toolkit:1.0"
)

for entry in "${CONTAINERS[@]}"; do
    SIF="${entry%%|*}"
    REF="${entry#*|}"
    TARGET="${DEST_DIR}/${SIF}"
    if [ -f "$TARGET" ] && [ "$FORCE" -eq 0 ]; then
        echo "Skipping existing image (pass --force to overwrite): ${TARGET}"
        continue
    fi
    echo "Pulling ${SIF} from ${REGISTRY}/${REF} ..."
    if [ "$FORCE" -eq 1 ]; then
        "$ENGINE" pull --force "$TARGET" "${REGISTRY}/${REF}"
    else
        "$ENGINE" pull "$TARGET" "${REGISTRY}/${REF}"
    fi
done

echo "All EGC-containers images are ready in ${DEST_DIR}"
