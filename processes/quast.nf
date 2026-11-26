process QUAST {
    cpus 2
    memory '2 GB'
    conda "${projectDir}/envs/quast.yml"
    container 'nanozoo/quast'
    publishDir "${params.outdir}", mode: 'copy'

    input:
    path assemblies, arity: '1..*' // list of contig files, min files number = 1
    path reference, stageAs: 'ref/reference.fa' // reference genome file (default assigned name for quast.py)

    output:
    path 'quast'

    script:
    def inputs = assemblies.collect { "'${it}'" }.join(' ')
    """
    quast.py ${inputs} -r "${reference}" --eukaryote --min-contig 500 \
        --threads ${task.cpus} -o quast
    test -s quast/report.tsv
    """
}
