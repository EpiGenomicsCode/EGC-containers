# ScriptManager + Samtools Apptainer / Singularity Container

Portable container bundling [ScriptManager](https://github.com/CEGRcode/scriptmanager) (with Java), [samtools](https://www.htslib.org/), and [HTSlib](https://www.htslib.org/) (`bgzip`, `tabix`, `htsfile`) built from source on minimal Debian Bookworm (`bitnami/minideb:bookworm`), designed for both Slurm HPC jobs and [OSG / HTCondor](https://portal.osg-htc.org/documentation/htc_workloads/using_software/containers/) high-throughput workloads.

Included upstream software:
- [ScriptManager](https://github.com/CEGRcode/scriptmanager) (`v0.15`, `default-jre`)
- [samtools](https://www.htslib.org/) (`v1.21`)
- [HTSlib](https://www.htslib.org/) (`v1.21`: `bgzip`, `tabix`, `htsfile`)

---

## Container Metadata

- **Definition file:** [`scriptmanager_samtools_1.3.def`](scriptmanager_samtools_1.3.def)
- **Output image:** `scriptmanager_samtools_1.3.sif`
- **Base image:** `bitnami/minideb:bookworm`
- **Install locations:**
  - `scriptmanager` wrapper: `/usr/bin/scriptmanager` (JAR at `/opt/ScriptManager.jar`)
  - `samtools`: `/opt/samtools/bin`
  - `htslib` (`bgzip`, `tabix`, `htsfile`): `/opt/htslib/bin`

---

## Building & Testing

```bash
# Build the container image (requires root or --fakeroot with sufficient build RAM)
apptainer build scriptmanager_samtools_1.3.sif scriptmanager_samtools_1.3.def

# Run built-in smoke tests and inspect labels
apptainer test scriptmanager_samtools_1.3.sif
apptainer inspect --labels scriptmanager_samtools_1.3.sif
```

---

## Usage Examples

### Samtools & HTSlib
```bash
apptainer exec scriptmanager_samtools_1.3.sif samtools index INPUT.bam
apptainer exec scriptmanager_samtools_1.3.sif bgzip -c INPUT.bed > INPUT.bed.gz
apptainer exec scriptmanager_samtools_1.3.sif tabix -p bed INPUT.bed.gz
```

### ScriptManager CLI
CLI invocations automatically pass `-Djava.awt.headless=true` for headless HPC/HTCondor nodes (0-argument launches preserve Swing GUI support when X11 is available). Set `JAVA_OPTS` to control JVM heap memory:
```bash
# Default JVM heap
apptainer exec scriptmanager_samtools_1.3.sif \
    scriptmanager coordinate-manipulation expand-bed INPUT.bed -c 1000 -o OUTPUT_1000bp.bed

# Custom JVM heap size
JAVA_OPTS="-Xmx4g" apptainer exec scriptmanager_samtools_1.3.sif \
    scriptmanager coordinate-manipulation expand-bed INPUT.bed -c 1000 -o OUTPUT_1000bp.bed
```
