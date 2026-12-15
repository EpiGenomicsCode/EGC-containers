# UCSC Kent Toolkit Apptainer / Singularity Container

Compact, portable container bundling the primary [UCSC Genome Browser Kent utilities](https://hgdownload.soe.ucsc.edu/downloads.html#utilities_downloads) (**v502**) for bigWig/bigBed/bedGraph track conversions, coordinate `liftOver`, and `.2bit` sequence operations alongside `pigz` and `curl`.

Included upstream utilities (`v502`):
- **BigWig / Wig / BedGraph:** `bedGraphToBigWig`, `bigWigToBedGraph`, `wigToBigWig`, `bigWigToWig`, `bigWigAverageOverBed`, `bigWigMerge`, `bigWigSummary`, `bigWigInfo`
- **BigBed:** `bedToBigBed`, `bigBedToBed`, `bigBedInfo`
- **Coordinate utilities:** `liftOver`, `bedSort`, `bedClip`
- **Sequence & genome utilities:** `faToTwoBit`, `twoBitToFa`, `twoBitInfo`, `fetchChromSizes`
- **Helpers:** `pigz` (`v2.8`), `curl`

---

## Container Metadata

- **Definition file:** [`ucsc_kent_toolkit_1.0.def`](ucsc_kent_toolkit_1.0.def)
- **Output image:** `ucsc_kent_toolkit_1.0.sif`
- **GHCR URI:** `oras://ghcr.io/epigenomicscode/egc-containers/ucsc_kent_toolkit:1.0`
- **Base image:** `mambaorg/micromamba:2.3.0-debian12-slim` (strict `conda-forge` + `bioconda` channels)
- **Install location:** `/opt/conda/bin` (on `PATH`)

---

## Pulling the Pre-Built Container (GHCR)

```bash
apptainer pull ucsc_kent_toolkit_1.0.sif oras://ghcr.io/epigenomicscode/egc-containers/ucsc_kent_toolkit:1.0
```

---

## Building & Testing

```bash
# Build from the definition file
apptainer build ucsc_kent_toolkit_1.0.sif ucsc_kent_toolkit_1.0.def

# Run built-in smoke tests, inspect labels, and view the embedded package manifest
apptainer test ucsc_kent_toolkit_1.0.sif
apptainer inspect --labels ucsc_kent_toolkit_1.0.sif
apptainer exec ucsc_kent_toolkit_1.0.sif cat /opt/egc-manifest.txt
```

---

## Usage Examples

### Convert a bedGraph Track to bigWig
```bash
apptainer exec ucsc_kent_toolkit_1.0.sif bash -c '
  bedSort signal.bedGraph signal.sorted.bedGraph
  bedClip signal.sorted.bedGraph hg38.chrom.sizes signal.clipped.bedGraph
  bedGraphToBigWig signal.clipped.bedGraph hg38.chrom.sizes signal.bw
'
```

### Coordinate Conversion (`liftOver`) Between Genome Builds
```bash
apptainer exec ucsc_kent_toolkit_1.0.sif liftOver \
    peaks_hg19.bed \
    hg19ToHg38.over.chain.gz \
    peaks_hg38.bed \
    peaks_unmapped.bed
```

### Convert BED to Indexed bigBed & Summarize bigWig Signal Over Peaks
```bash
apptainer exec ucsc_kent_toolkit_1.0.sif bedSort peaks.bed peaks.sorted.bed
apptainer exec ucsc_kent_toolkit_1.0.sif bedToBigBed peaks.sorted.bed hg38.chrom.sizes peaks.bb
apptainer exec ucsc_kent_toolkit_1.0.sif bigWigAverageOverBed signal.bw peaks.sorted.bed peak_signal.tab
```

### Build and Query a `.2bit` Genome Archive
```bash
apptainer exec ucsc_kent_toolkit_1.0.sif faToTwoBit hg38.fa hg38.2bit
apptainer exec ucsc_kent_toolkit_1.0.sif twoBitInfo hg38.2bit hg38.chrom.sizes
apptainer exec ucsc_kent_toolkit_1.0.sif twoBitToFa -bed=peaks.bed hg38.2bit peaks.fa
```
