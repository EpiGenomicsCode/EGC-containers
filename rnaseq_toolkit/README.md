# RNA-seq Toolkit Apptainer / Singularity Container

Portable container bundling splice-aware RNA-seq alignment, read counting, and alignment-free transcript quantification tools from [Bioconda](https://bioconda.github.io/).

Included upstream software:
- [STAR](https://github.com/alexdobin/STAR) (`v2.7.11b`)
- [Salmon](https://github.com/COMBINE-lab/salmon) (`v1.10.3`)
- [Kallisto](https://github.com/pachterlab/kallisto) (`v0.51.1`)
- [samtools](https://www.htslib.org/) (`v1.21`)
- [HTSeq](https://htseq.readthedocs.io/en/latest/) (`v2.0.9`)
- [Subread (`featureCounts`)](https://subread.sourceforge.net/) (`v2.1.1`)

---

## Container Metadata

- **Definition file:** [`rnaseq_toolkit_1.0.def`](rnaseq_toolkit_1.0.def)
- **Output image:** `rnaseq_toolkit_1.0.sif`
- **Base image:** `continuumio/miniconda3:23.5.2-0`
- **Install location:** `/opt/conda/bin` (on `PATH`)

---

## Building & Testing

```bash
# Build the container image
apptainer build rnaseq_toolkit_1.0.sif rnaseq_toolkit_1.0.def

# Run built-in smoke tests and inspect labels
apptainer test rnaseq_toolkit_1.0.sif
apptainer inspect --labels rnaseq_toolkit_1.0.sif
```

---

## Usage Examples

### STAR Alignment & BAM Indexing
```bash
apptainer exec rnaseq_toolkit_1.0.sif STAR \
    --runThreadN 8 \
    --genomeDir star_index \
    --readFilesIn reads_1.fq reads_2.fq \
    --outSAMtype BAM SortedByCoordinate \
    --outFileNamePrefix sample1_

apptainer exec rnaseq_toolkit_1.0.sif samtools index sample1_Aligned.sortedByCoord.out.bam
```

### Gene-Level Read Counting (`htseq-count` & `featureCounts`)
```bash
apptainer exec rnaseq_toolkit_1.0.sif htseq-count \
    -f bam -r pos -s no -t exon -i gene_id \
    sample1_Aligned.sortedByCoord.out.bam annotation.gtf > counts_htseq.txt

apptainer exec rnaseq_toolkit_1.0.sif featureCounts \
    -T 8 -t exon -g gene_id -a annotation.gtf \
    -o counts_featureCounts.txt sample1_Aligned.sortedByCoord.out.bam
```

### Alignment-Free Transcript Quantification (`salmon` & `kallisto`)
```bash
apptainer exec rnaseq_toolkit_1.0.sif salmon quant \
    -i transcript_index -l A \
    -1 reads_1.fq -2 reads_2.fq \
    -p 8 -o salmon_quant

apptainer exec rnaseq_toolkit_1.0.sif kallisto quant \
    -i transcript_index.idx -o kallisto_quant -b 100 \
    reads_1.fq reads_2.fq
```
