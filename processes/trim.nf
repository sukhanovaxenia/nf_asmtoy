process TRIM {
    tag "${sample}"
    cpus 2
    memory '1 GB'
    conda "${projectDir}/envs/fastp.yml"
    container 'nanozoo/fastp'
    publishDir "${params.outdir}/qc", mode: 'copy', pattern: '*.fastp.*'

    input:
    tuple val(sample), path(r1, stageAs: 'mate1.fastq.gz'), path(r2, stageAs: 'mate2.fastq.gz')

    output:
    tuple val(sample), path("${sample}.R1.fq.gz"), path("${sample}.R2.fq.gz"), emit: reads
    path "${sample}.fastp.html"
    path "${sample}.fastp.json"

    script:
    """
    fastp --thread ${task.cpus} --detect_adapter_for_pe --cut_tail \
        --length_required 50 --qualified_quality_phred 20 \
        -i "${r1}" -I "${r2}" -o '${sample}.R1.fq.gz' -O '${sample}.R2.fq.gz' \
        --html '${sample}.fastp.html' --json '${sample}.fastp.json'
    """
}
