process ASSEMBLE {
    tag "${sample}"
    cpus 2
    memory '4 GB'
    conda "${projectDir}/envs/spades.yml"
    container 'getwilds/spades'
    publishDir "${params.outdir}/assemblies", mode: 'copy'

    input:
    tuple val(sample), path(r1), path(r2)

    output:
    tuple val(sample), path("${sample}.fasta"), emit: contigs

    script:
    """
    spades.py --only-assembler -1 '${r1}' -2 '${r2}' \
        -t ${task.cpus} -m ${task.memory.toGiga()} -o assembly
    test -s assembly/contigs.fasta
    cp assembly/contigs.fasta '${sample}.fasta'
    """
}
