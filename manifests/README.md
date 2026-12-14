# Container Package Manifests

Every EGC container image bakes a complete snapshot of its resolved software environment at build time into `/opt/egc-manifest.txt` inside the `.sif` image.

## Inspecting a manifest directly from any `.sif`

```bash
apptainer exec bedtools_2.31.1.sif cat /opt/egc-manifest.txt
```

## Exporting manifests locally

To export formatted manifests (image SHA256, size, OCI labels, and full package list) for every built `.sif` in your working directory into `manifests/`:

```bash
make manifests
```

Or for a single `.sif` image:

```bash
bash scripts/export_manifest.sh bedtools_2.31.1.sif manifests/
```

## CI-generated manifests

Each GitHub Actions workflow run automatically exports `<container>.manifest.txt` for every container built:

- Uploaded as a **90-day downloadable workflow artifact** (`manifest-<target>`) on the workflow run page.
- Embedded inside a collapsible **Package manifest** section in the GitHub Actions job summary alongside the image size, SHA256 checksum, and `oras://ghcr.io/...` pull URI.
