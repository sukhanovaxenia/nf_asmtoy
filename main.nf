#!/usr/bin/env nextflow

include { TRIM }     from './processes/trim'
include { ASSEMBLE } from './processes/assemble'
include { QUAST }    from './processes/quast'

workflow {
    if (!params.input || !params.reference) {
        error 'Supply --input samples.csv and --reference genome.fa, or run -profile test,conda.'
    }

    sheet = file(params.input, checkIfExists: true, glob: false)
    reference = file(params.reference, checkIfExists: true, glob: false)

    reads = channel.of(sheet)
        .splitCsv(header: true)
        .toList()
        .flatMap { rows -> // Validate the samplesheet and convert to a channel of tuples (id, read1, read2)
            if (!rows) error 'The samplesheet contains no samples.'
            def seen = [] as Set
            rows.collect { row -> // Validate each row and convert to a tuple
                if (!row.sample) error "Missing sample ID in samplesheet row: ${row}"
                def id = row.sample?.trim()
                if (!id || !(id ==~ /[A-Za-z0-9][A-Za-z0-9_-]*/)) {
                    error "Invalid sample ID: '${id}'. Use letters, digits, underscores or hyphens."
                }
                if (!seen.add(id)) error "Duplicate sample ID: ${id}"
                if (!row.read1?.trim() || !row.read2?.trim()) error "Missing read1 or read2 for ${id}"
                def mates = [row.read1, row.read2].collect { entry -> // Validate that the read files exist and resolve their paths
                    file(sheet.parent.resolve(entry.trim()).normalize(), checkIfExists: true, glob: false)
                }
                if (mates[0] == mates[1]) error "Both mates point to the same file for ${id}"
                tuple(id, mates[0], mates[1])
            }
        }

    // Run the workflow
    TRIM(reads)
    ASSEMBLE(TRIM.out.reads)
    contigs = ASSEMBLE.out.contigs.map { id, fasta -> fasta }.collect(sort: { a, b -> a.name <=> b.name })
    QUAST(contigs, reference)
}
