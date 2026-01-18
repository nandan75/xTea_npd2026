process run_xTea_SVA_tumor {
  //errorStrategy 'ignore' // Ignore errors
  tag "run_xTea_SVA_tumor : ${sample_id}"
  //container 'oras://community.wave.seqera.io/library/diamond_humann_metaphlan:48aa97aac98f2538'
  //container diamond_humann_metaphlan_sif
  publishDir "${params.outdir}/${sample_id}/tumor_only/", mode: 'symlink'


input:
  tuple val(sample_id), path(tumor), path(normal), path(tumor_bai), path(normal_bai), val(purity)
  path(XTEA_PATH)
  path(REP_LIB)
  path(REF)
  path(GENE)
  path(xtea_singularity_image)

output:
  tuple val(sample_id), path("SVA/*.vcf"), emit: SVA_vcf ,  optional: true

script:

  """
  module load singularity

  # -------- VARIABLES ----------------
 REP_LIB=\$(realpath "${REP_LIB}")
 XTEA_PATH=\$(realpath "${XTEA_PATH}")

 SVA_ANNOTATION=${REP_LIB}/SVA/hg38/hg38_SVA.out
 SVA_ANNOTATION1=${REP_LIB}/SVA/hg38/hg38_SVA.out
 SVA_L1_COPY_WITH_FLANK=${REP_LIB}/SVA/hg38/hg38_SVA_copies_with_flank.fa
 SVA_SF_FLANK=${REP_LIB}/SVA/hg38/hg38_FL_SVA_flanks_3k.fa
 SVA_L1_CNS=${REP_LIB}/consensus/SVA.fa 


 # SPECIFIC 
 PREFIX=SVA  
 
 BAM_LIST=\${PREFIX}/bam_list.txt
 #BAM1=\${PREFIX}/10X_phased_possorted_bam.bam
 #BARCODE_BAM=\${PREFIX}/10X_barcode_indexed.sorted.bam
 TMP=\${PREFIX}/tmp/
 TMP_CLIP=\${PREFIX}/tmp/clip/
 TMP_CNS=\${PREFIX}/tmp/cns/
 TMP_TNSD=\${PREFIX}/tmp/transduction/

 # -----------------------------------

  # Enable error handling but continue the script on failure
  set +e

  mkdir -p \${PREFIX}/tmp/{clip,cns/asm,igv,transduction}
  #mkdir -p pub_clip
  mkdir -p pub_clip/0/

  # NORMAL / TUMOR !  
  echo -e "${sample_id}\t${tumor}" >  \${PREFIX}/bam_list1.txt
  echo -e "${tumor}\tillumina" > \${PREFIX}/bam_list.txt 
  echo -e "${sample_id}" >  \${PREFIX}/sample_id.txt


  ln -s ../../\${PREFIX} pub_clip/0/\${PREFIX}


  singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py -C -i \${BAM_LIST} --lc 3 --rc 3 --cr 1  -r \${SVA_L1_COPY_WITH_FLANK}  -a \${SVA_ANNOTATION} --cns \${SVA_L1_CNS} --ref ${REF} -p \${TMP} -o \${PREFIX}/candidate_list_from_clip.txt -n ${task.cpus} --cp pub_clip/
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py  -D -i \${PREFIX}/candidate_list_from_clip.txt --nd 5 --ref ${REF} -a \${SVA_ANNOTATION} -b \${BAM_LIST} -p \${TMP} -o \${PREFIX}/candidate_list_from_disc.txt -n ${task.cpus}
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py -N --cr 3 --nd 5 -b \${BAM_LIST} -p \${TMP_CNS} --fflank \${SVA_SF_FLANK} --flklen 3000 -n ${task.cpus} -i \${PREFIX}/candidate_list_from_disc.txt -r \${SVA_L1_CNS} --ref ${REF} -a \${SVA_ANNOTATION} -o \${PREFIX}/candidate_disc_filtered_cns.txt
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --transduction --cr 3 --nd 5 -b \${BAM_LIST} -p \${TMP_TNSD} --fflank \${SVA_SF_FLANK} --flklen 3000 -n ${task.cpus} -i \${PREFIX}/candidate_disc_filtered_cns.txt -r \${SVA_L1_CNS} --ref ${REF} --input2 \${PREFIX}/candidate_list_from_disc.txt.clip_sites_raw_disc.txt --rtype 1 -a \${SVA_ANNOTATION1}    -o \${PREFIX}/candidate_disc_filtered_cns2.txt
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --sibling --cr 3 --nd 5 -b \${BAM_LIST} -p \${TMP_TNSD} --fflank \${SVA_SF_FLANK} --flklen 3000 -n ${task.cpus} -i \${PREFIX}/candidate_disc_filtered_cns2.txt -r \${SVA_L1_CNS} --ref ${REF} --input2 \${PREFIX}/candidate_list_from_disc.txt.clip_sites_raw_disc.txt --rtype 1 -a \${SVA_ANNOTATION1} --blacklist ${params.BLACK_LIST}    -o \${PREFIX}/candidate_sibling_transduction2.txt
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --postF --rtype 1 -p \${TMP_CNS} -n ${task.cpus} -i \${PREFIX}/candidate_disc_filtered_cns2.txt -a \${SVA_ANNOTATION1}   -o \${PREFIX}/candidate_disc_filtered_cns_post_filtering.txt
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --postF --rtype 1 -p \${TMP_CNS} -n ${task.cpus} -i \${PREFIX}/candidate_disc_filtered_cns2.txt.high_confident -a \${SVA_ANNOTATION1} --blacklist ${params.BLACK_LIST}   -o \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering.txt
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --gene -a ${GENE} -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering.txt  -n ${task.cpus} -o \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering_with_gene.txt
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --gntp_classify -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering_with_gene.txt  -n 1 --model ${XTEA_PATH}/xtea/genotyping/DF21_model_1_2  -o \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering_with_gene_gntp.txt
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --gVCF -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering_with_gene_gntp.txt  -o \${PREFIX} -b \${BAM_LIST} --ref ${REF} --rtype 1
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --igv --single_sample -p \${PREFIX}/tmp/igv -b \${PREFIX}/bam_list1.txt -i \${PREFIX}/candidate_disc_filtered_cns.txt  --ref ${REF} -e 1000 -n ${task.cpus} -o \${PREFIX}/tmp/igv/bamsnap_screenshot.txt
singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/x_TEA_main.py --igv --single_sample -p \${PREFIX}/tmp/igv -b \${PREFIX}/bam_list1.txt -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering.txt  --ref ${REF} -e 1000 -n ${task.cpus} -o \${PREFIX}/tmp/igv/bamsnap_screenshot_hc.txt





  """

} 
