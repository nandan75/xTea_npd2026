#!/usr/bin/env nextflow

// To use DSL-2 will need to include this
nextflow.enable.dsl=2

// Default command to launch is:
//                              nextflow run main.nf -profile [load_profile],[dataset_profile]
//                              where [load_profile] is the profile for your machine and [dataset_profile] the one for your datasets paths and variables!



//params.fqpattern = "*.bam"

// Import processes or subworkflows to be run in the workflow


// xTea

// Download using copyq
include { download_references_and_images } from './modules/download_references_and_images'

// Tumor-Normal
include { run_xTea_L1 } from './modules/run_xTea_L1'
include { run_xTea_Alu } from './modules/run_xTea_Alu'
include { run_xTea_SVA } from './modules/run_xTea_SVA'

// Normal-only
include { run_xTea_L1_normal } from './modules/run_xTea_L1_normal'
include { run_xTea_Alu_normal } from './modules/run_xTea_Alu_normal'
include { run_xTea_SVA_normal } from './modules/run_xTea_SVA_normal'


// Tumor-only
include { run_xTea_L1_tumor } from './modules/run_xTea_L1_tumor'
include { run_xTea_Alu_tumor } from './modules/run_xTea_Alu_tumor'
include { run_xTea_SVA_tumor } from './modules/run_xTea_SVA_tumor'



// Print a header for your pipeline
log.info """\

=======================================================================================
O N T - B A C P A C K - nf
=======================================================================================

Created by TODO NAME
Find documentation @ TODO INSERT LINK
Cite this pipeline @ TODO INSERT DOI

=======================================================================================
Workflow run parameters
=======================================================================================
input       : ${params.input}
results     : ${params.outdir}
workDir     : ${workflow.workDir}
=======================================================================================

"""


/// Help function
// This is an example of how to set out the help function that
// will be run if run command is incorrect or missing.

def helpMessage() {
    log.info"""
  Usage:  nextflow run main.nf --input_directory <path to directory>

  Required Arguments:

  --input_directory   Specify full path and name of directory.
//  --samplesheet       Spectify full path and name of samplesheet csv.

  Optional Arguments:

  --outdir              Specify path to output directory.
  --multiqc_config      Configure multiqc reports
  --sequencing_summary  Sequencing summary log from sequencer

""".stripIndent()
}



// Define workflow structure. Include some input/runtime tests here.
// See https://www.nextflow.io/docs/latest/dsl2.html?highlight=workflow#workflow
workflow {
    if (!params.samples) {
        error "Missing required parameter: --samples"
    }

    bamFilesChannel = Channel
    .fromPath(params.samples)
    .splitCsv(header: true)
    .map { row -> 
        def sample_id = row.sample_id
        def tumor = file(row.tumor_path)
        def normal = file(row.normal_path)
 
        def tumor_bai = file(row.tumor_bai_path)
        def normal_bai = file(row.normal_bai_path)

	def purity = row.purity.toDouble() 
    
        tuple(sample_id, tumor, normal, tumor_bai, normal_bai, purity)
    }
    

    //Download
    download_references_and_images()

    //download_references_and_images.out.rep_lib.view { "Downloaded folder path: $it" }
    
    XTEA_PATH=download_references_and_images.out.xTea_git
    REP_LIB=download_references_and_images.out.rep_lib
    REF=download_references_and_images.out.REF
    GENE=download_references_and_images.out.GENE
    xtea_singularity_image=download_references_and_images.out.xtea_image    
  


    // Tumor-Normal mode
    run_xTea_L1(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE,xtea_singularity_image)
    //run_xTea_Alu(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE,xtea_singularity_image)
    //run_xTea_SVA(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE,xtea_singularity_image)

    // Normal-only mode
    //run_xTea_L1_normal(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE,xtea_singularity_image)
    //run_xTea_Alu_normal(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE) 
    //run_xTea_SVA_normal(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE) 

    // Tumor-only mode
    //run_xTea_L1_tumor(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE,xtea_singularity_image)
    //run_xTea_Alu_tumor(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE,xtea_singularity_image) 
    //run_xTea_SVA_tumor(bamFilesChannel,XTEA_PATH,REP_LIB,REF,GENE,xtea_singularity_image) 


	}


    


