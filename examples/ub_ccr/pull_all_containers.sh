#!/usr/bin/env bash
set -euo pipefail

# Pull all 10 version-pinned EGC-containers .sif images from GHCR into a shared directory.
# Usage (on a UB CCR compute node or interactive job):
#   bash pull_all_containers.sh /projects/academic/<your_group>/containers

DEST_DIR="${1:-.}"
REGISTRY="oras://ghcr.io/epigenomicscode/egc-containers"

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
    "fithichip_11.0.sif|fithichip:11.0"
    "meme_5.5.8.sif|meme:5.5.8"
    "meme_5.5.8_mpi.sif|meme_mpi:5.5.8"
    "qc_trim_toolkit_1.0.sif|qc_trim_toolkit:1.0"
    "rnaseq_toolkit_1.0.sif|rnaseq_toolkit:1.0"
    "scriptmanager_samtools_1.3.sif|scriptmanager_samtools:1.3"
)

for entry in "${CONTAINERS[@]}"; do
    SIF="${entry%%|*}"
    REF="${entry#*|}"
    TARGET="${DEST_DIR}/${SIF}"
    if [ -f "$TARGET" ]; then
        echo "Skipping existing image: ${TARGET}"
        continue
    fi
    echo "Pulling ${SIF} from ${REGISTRY}/${REF} ..."
    "$ENGINE" pull "$TARGET" "${REGISTRY}/${REF}"
done

echo "All EGC-containers images are ready in ${DEST_DIR}"
