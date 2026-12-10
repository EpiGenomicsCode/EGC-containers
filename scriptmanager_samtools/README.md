## Singularity container `scriptmanager_samtools`

This repository contains a Singularity/Apptainer definition file for building a portable container with samtools, htslib, and ScriptManager installed from source on a minimal OS (`bitnami/minideb:bookworm`).

Current included algorithms:
- [samtools=1.21](https://www.htslib.org/)
- [htslib=1.21](https://www.htslib.org/) (`bgzip`, `tabix`, `htsfile`)
- [scriptmanager=0.15](https://github.com/CEGRcode/scriptmanager) (`default-jre`)

---
Future changes:
- Reduce storage footprint: once binaries are compiled, could remove samtools and htslib source
---

We built a Singularity container with both ScriptManager (and Java) and [samtools](https://www.htslib.org/) for running the HTCondor jobs (plus unzip for unpackaging YEP downloads). Read more about using containers on OSG [here](https://portal.osg-htc.org/documentation/htc_workloads/using_software/containers/).

### Build Command

```
singularity build scriptmanager_samtools_1.3.sif scriptmanager_samtools_1.3.def
```
- Note: On shared HPC login nodes with strict memory limits (e.g., ROAR), build on a compute/interactive node with `--fakeroot` (if supported) or via an external builder such as [Sylabs Cloud](https://cloud.sylabs.io/).

### Run command

Example command to run samtools
```
singularity exec scriptmanager_samtools_1.3.sif samtools index INPUT.bam
```

Example command to run scriptmanager (CLI commands automatically run in headless JVM mode; set `JAVA_OPTS` to customize JVM heap size)
```
singularity exec scriptmanager_samtools_1.3.sif scriptmanager coordinate-manipulation expand-bed INPUT.bed -c 1000 -o OUTPUT_1000bp.bed
JAVA_OPTS="-Xmx4g" singularity exec scriptmanager_samtools_1.3.sif scriptmanager coordinate-manipulation expand-bed INPUT.bed -c 1000 -o OUTPUT_1000bp.bed
```
