# nf_asmtoy

Assemble paired-end yeast reads with SPAdes and compare each assembly against the same reference with QUAST. The included exercise runs on a 20 kb fragment of *Saccharomyces cerevisiae* S288C chromosome I. It demonstrates the assembly branch of the larger Snakemake workflow in three Nextflow DSL2 processes.

## 1. Start with a known input

Run these commands from the directory containing `main.nf`. You need Nextflow 24.10 or later, a Java version supported by your Nextflow installation, and Conda on your PATH. The demo was tested with Nextflow 26.10.4. The largest single task requests 2 CPUs and 4 GB RAM.

```bash
nextflow -version
conda --version
cat demo/samples.csv
```

Each row describes one paired-end library. File paths may be absolute or relative to the CSV. Supply gzip-compressed FASTQs, one R1 and one R2 per sample, and one uncompressed reference FASTA. Use unique sample IDs containing letters, digits, hyphens or underscores, starting with a letter or digit.

The reference is bases 40,001–60,000 inclusive of RefSeq NC_001133.9 (assembly GCF_000146045.2). Both libraries contain error-free simulated 2 × 150 bp reads from that fragment. Fragment lengths were drawn uniformly from 260–380 bp and starts uniformly over valid positions. The two libraries have 4,000 and 3,000 pairs (60× and 45× nominal depth, random seeds 11 and 29). They are independent samplings of the same sequence. All demo inputs are included.

## 2. Run the demo

On the development Mac, the following command reuses the installed `genome_assembly` and `assembly_qc` environments under `~/miniconda3/envs`. It is the shortest route to reproducing the tested run.

```bash
nextflow -c conf/existing-envs.config run . -profile test,conda -with-trace
```

For a course reviewer or a fresh machine, let Nextflow create each environment from the versioned YAML files in `envs/`. First-time installation requires access to conda-forge and Bioconda.

```bash
nextflow run . -profile test,conda -with-trace
```

The `test` profile supplies the demo CSV and reference. The `conda` profile enables the software environments. The process definitions are shared by both commands.

## 3. Trace one sample through the code

| Open | Corresponding Snakemake rule | What to follow |
| --- | --- | --- |
| `main.nf` | Sample expansion in the Snakefile | Read the CSV, resolve the two files, and emit one tuple containing the sample ID, R1 and R2. |
| `processes/trim.nf` | `trim` in `reads.smk` | fastp trims paired reads and writes per-sample HTML and JSON. The named `reads` output carries the ID and both trimmed mates downstream. |
| `processes/assemble.nf` | `spades` in `assembly.smk` | SPAdes receives exactly one trimmed library per task. The toy run uses assembly-only mode and returns a sample-named contig FASTA. |
| `processes/quast.nf` | `quast` in `assembly.smk` | One QUAST task compares all FASTAs against the shared reference. It reports statistics for contigs of at least 500 bp and also includes size-threshold counts. |

Start with `TRIM`. Compare its `input:` tuple with the tuple built in `main.nf`, then compare its `output:` tuple with the input to `ASSEMBLE`. The sample ID travels with the files, even if another sample finishes first. `publishDir` copies reports to the results directory. Downstream processes consume the files through channels.

Finally, find `collect` in `main.nf`. It waits for all assemblies, sorts the sample-named FASTAs by filename and emits a single list for QUAST. For two libraries, the trace should therefore show two trimming tasks, two assembly tasks and one assessment task.

## 4. Inspect the results

```bash
ls results/qc results/assemblies
cat results/quast/report.tsv
```

Open `results/qc/yeast_A.fastp.html` to compare read counts before and after filtering. Open `results/quast/report.html` to compare the assemblies. SPAdes assembles the reads de novo. Only QUAST receives the reference, so its genome fraction measures coverage of the supplied fragment.

| Observed in the demo | yeast_A | yeast_B |
| --- | ---: | ---: |
| Contigs ≥500 bp | 1 | 1 |
| Total assembled length (bp) | 19,999 | 19,991 |
| N50 (bp) | 19,999 | 19,991 |
| Reference covered (%) | 99.995 | 99.955 |
| Misassemblies reported | 0 | 0 |

Each sample has one retained contig, so its N50 equals its assembled length. For this exercise, reference coverage gives a more direct check of how much of the known fragment was recovered. Small differences can occur across software builds.

## 5. Run the one-sample exercise and resume it

Create a new sheet alongside the demo CSV so its relative paths continue to resolve. Give this run its own output directory. The following commands use the existing environments on the development Mac. For a fresh installation, omit `-c conf/existing-envs.config`.

```bash
head -n 2 demo/samples.csv > demo/one_sample.csv
nextflow -c conf/existing-envs.config run . -profile conda \
    --input demo/one_sample.csv --reference demo/chrI_fragment.fa \
    --outdir results-one -with-trace
nextflow -c conf/existing-envs.config run . -profile conda \
    --input demo/one_sample.csv --reference demo/chrI_fragment.fa \
    --outdir results-one -resume
```

The first command that runs Nextflow should execute three tasks and produce a QUAST report with one sample column. The repeated run should mark those tasks as cached. Keep `work/` and `.nextflow/` between runs so Nextflow can find the intermediates and cache metadata.

For your own yeast data, supply the same CSV columns (`sample,read1,read2`), the appropriate reference, and a new output directory. On a full genome, adjust the assembly memory and CPU request in `processes/assemble.nf` to suit the input. The exercise covers trimming, de novo assembly and assessment. Scaffolding, annotation, variant calling and comparative genomics belong to the larger project.

## Dependencies and attribution

The process environments pin fastp 1.0.1, SPAdes 4.2.0 and QUAST 5.3.0. The original course template's MIT notice is included in `LICENSE`.

[Nextflow Conda environments](https://docs.seqera.io/nextflow/conda) · [fastp](https://github.com/OpenGene/fastp) · [SPAdes manual](https://ablab.github.io/spades/running.html) · [QUAST manual](https://quast.sourceforge.net/docs/manual.html) · [S288C chromosome I](https://www.ncbi.nlm.nih.gov/nuccore/NC_001133.9)
