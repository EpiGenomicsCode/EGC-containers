#!/usr/bin/env bash
set -euo pipefail

SIF_PATH="${1:?Usage: $0 <path/to/container.sif> [output_dir]}"
OUT_DIR="${2:-manifests}"

if [ ! -f "$SIF_PATH" ]; then
    echo "ERROR: Container image not found: $SIF_PATH" >&2
    exit 1
fi

ENGINE="${CONTAINER_ENGINE:-$(command -v apptainer || command -v singularity || true)}"
if [ -z "$ENGINE" ]; then
    echo "ERROR: Neither apptainer nor singularity found in PATH" >&2
    exit 1
fi

mkdir -p "$OUT_DIR"

SIF_BASE="$(basename "$SIF_PATH")"
SIF_STEM="${SIF_BASE%.sif}"
OUT_FILE="${OUT_DIR}/${SIF_STEM}.manifest.txt"

if command -v sha256sum >/dev/null 2>&1; then
    SHA256="$(sha256sum "$SIF_PATH" | awk '{print $1}')"
elif command -v shasum >/dev/null 2>&1; then
    SHA256="$(shasum -a 256 "$SIF_PATH" | awk '{print $1}')"
else
    SHA256="unavailable"
fi

SIZE_H="$(du -h "$SIF_PATH" | awk '{print $1}')"

{
    echo "# EGC-containers Package Manifest"
    echo "Image: ${SIF_BASE}"
    echo "Size: ${SIZE_H}"
    echo "SHA256: ${SHA256}"
    echo "Exported-UTC: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    echo ""
    echo "## Container Labels"
    "$ENGINE" inspect --labels "$SIF_PATH"
    echo ""
    echo "## Installed Packages (/opt/egc-manifest.txt)"
    "$ENGINE" exec "$SIF_PATH" cat /opt/egc-manifest.txt
} > "$OUT_FILE"

echo "Wrote manifest: ${OUT_FILE}"
