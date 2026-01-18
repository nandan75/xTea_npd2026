process run_xTea_Alu {
  //errorStrategy 'ignore' // Ignore errors
  tag ":${sample_id}"

  publishDir "${params.outdir}/${sample_id}/tumour_normal/", mode: 'copy'


input:
  tuple val(sample_id), path(tumor), path(normal), path(tumor_bai), path(normal_bai), val(purity)
  path(XTEA_PATH)
  path(REP_LIB)
  path(REF)
  path(GENE)
  path(xtea_singularity_image)

output:
  tuple val(sample_id), path("Alu/*.vcf"), emit:Alu_vcf ,  optional: true


script:

  """
  module load singularity

  # -------- VARIABLES ----------------
  REP_LIB=\$(realpath "${REP_LIB}")
 XTEA_PATH=\$(realpath "${XTEA_PATH}")

 
  Alu_ANNOTATION=${REP_LIB}/Alu/hg38/hg38_Alu.out
  Alu_ANNOTATION1=${REP_LIB}/Alu/hg38/hg38_Alu.out
  Alu_L1_COPY_WITH_FLANK=${REP_LIB}/Alu/hg38/hg38_AluJabc_copies_with_flank.fa
  Alu_SF_FLANK='null'
  Alu_L1_CNS=${REP_LIB}/consensus/ALU.fa

  PREFIX=Alu

  BAM_LIST=\${PREFIX}/bam_list.txt
  BAM1=\${PREFIX}/10X_phased_possorted_bam.bam
  BARCODE_BAM=\${PREFIX}10X_barcode_indexed.sorted.bam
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


  echo -e "${sample_id}\t${tumor}" >  \${PREFIX}/bam_list1.txt
  echo -e "${normal}" >  \${PREFIX}/bam_list2.txt
  echo -e "${sample_id}\t${tumor}\t${normal}" >  \${PREFIX}/bam_list3.txt
  echo -e "${tumor}\tillumina" > \${PREFIX}/bam_list.txt 
  echo -e "${sample_id}" >  \${PREFIX}/sample_id.txt


  #ln -s ../../Alu pub_clip/0/Alu
  ln -s ../../\${PREFIX} pub_clip/0/\${PREFIX}

# ======================================================================================================

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py -C -i \${BAM_LIST} --lc 3 --rc 3 --cr 1  -r \${Alu_L1_COPY_WITH_FLANK}  -a \${Alu_ANNOTATION} --cns \${Alu_L1_CNS} --ref ${REF} -p \${TMP} -o \${PREFIX}/candidate_list_from_clip.txt  -n ${task.cpus} --cp pub_clip/ --purity ${purity}   --tumor

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py  -D -i \${PREFIX}/candidate_list_from_clip.txt --nd 5 --ref ${REF} -a \${Alu_ANNOTATION} -b \${BAM_LIST} -p \${TMP} -o \${PREFIX}/candidate_list_from_disc.txt -n ${task.cpus} --purity ${purity}  --tumor

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py -N --cr 3 --nd 5 -b \${BAM_LIST} -p \${TMP_CNS} --fflank \${Alu_SF_FLANK} --flklen 3000 -n ${task.cpus} -i \${PREFIX}/candidate_list_from_disc.txt -r \${Alu_L1_CNS} --ref ${REF} -a \${Alu_ANNOTATION} -o \${PREFIX}/candidate_disc_filtered_cns.txt --purity ${purity}  --tumor

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --transduction --cr 3 --nd 5 -b \${BAM_LIST} -p \${TMP_TNSD} --fflank \${Alu_SF_FLANK} --flklen 3000 -n ${task.cpus} -i \${PREFIX}/candidate_disc_filtered_cns.txt -r \${Alu_L1_CNS} --ref ${REF} --input2 \${PREFIX}/candidate_list_from_disc.txt.clip_sites_raw_disc.txt --rtype 1 -a \${Alu_ANNOTATION1} --purity ${purity} --tumor  -o \${PREFIX}/candidate_disc_filtered_cns2.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --sibling --cr 3 --nd 5 -b \${BAM_LIST} -p \${TMP_TNSD} --fflank \${Alu_SF_FLANK} --flklen 3000 -n ${task.cpus} -i \${PREFIX}/candidate_disc_filtered_cns2.txt -r \${Alu_L1_CNS} --ref ${REF} --input2 \${PREFIX}/candidate_list_from_disc.txt.clip_sites_raw_disc.txt --rtype 1 -a \${Alu_ANNOTATION1} --blacklist ${params.BLACK_LIST} --purity ${purity} --tumor  -o \${PREFIX}/candidate_sibling_transduction2.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --postF --rtype 1 -p \${TMP_CNS} -n ${task.cpus} -i \${PREFIX}/candidate_disc_filtered_cns2.txt -a \${Alu_ANNOTATION1} --tumor  -o \${PREFIX}/candidate_disc_filtered_cns_post_filtering.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --postF --rtype 1 -p \${TMP_CNS} -n ${task.cpus} -i \${PREFIX}/candidate_disc_filtered_cns2.txt.high_confident -a \${Alu_ANNOTATION1} --blacklist ${params.BLACK_LIST} --tumor  -o \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --gene -a ${GENE} -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering.txt  -n ${task.cpus} -o \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering_with_gene.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --gVCF -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering_with_gene.txt  -o \${PREFIX}  -b \${BAM_LIST} --ref ${REF} --rtype 1

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --igv --single_sample -p \${PREFIX}/tmp/igv -b \${PREFIX}/bam_list1.txt -i \${PREFIX}/candidate_disc_filtered_cns.txt  --ref ${REF} -e 1000 -n ${task.cpus} -o \${PREFIX}/tmp/igv/bamsnap_screenshot.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --igv --single_sample -p \${PREFIX}/tmp/igv -b \${PREFIX}/bam_list1.txt -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering.txt  --ref ${REF} -e 1000 -n ${task.cpus} -o \${PREFIX}/tmp/igv/bamsnap_screenshot_hc.txt



singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --case_control -p \${TMP_CNS} -b \${PREFIX}/bam_list2.txt -n ${task.cpus} -r \${Alu_L1_CNS} -i \${PREFIX}/candidate_disc_filtered_cns_post_filtering.txt  --ref ${REF} --cr 3 --nd 5 --fflank \${Alu_SF_FLANK} --flklen 3000 -o \${PREFIX}/candidate_disc_filtered_cns_post_filtering_somatic.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --case_control --somatic_hc -p \${TMP_CNS} -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering.txt  --input2 \${PREFIX}/candidate_disc_filtered_cns_post_filtering_somatic.txt -n ${task.cpus} --fflank \${Alu_SF_FLANK} --flklen 3000 -o \${PREFIX}/candidate_disc_filtered_cns_high_confident_post_filtering_somatic.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --igv --single_sample -p \${PREFIX}/tmp/igv -b \${PREFIX}/bam_list3.txt -i \${PREFIX}/candidate_disc_filtered_cns2.txt  --ref 'hg38' -e 500 -o \${PREFIX}/tmp/igv/igv_screenshot.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --igv --single_sample -p \${PREFIX}/tmp/igv -b \${PREFIX}/bam_list3.txt -i \${PREFIX}/candidate_disc_filtered_cns_high_confident_post_filtering_somatic.txt  --ref 'hg38' -e 500 -o \${PREFIX}/tmp/igv/igv_screenshot_somatic.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --igv --single_sample -p \${PREFIX}/tmp/igv -b \${PREFIX}/bam_list3.txt -i \${PREFIX}/candidate_disc_filtered_cns2.txt  --ref ${REF} -e 1000 -n ${task.cpus} -o \${PREFIX}/tmp/igv/bamsnap_screenshot.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --igv --single_sample -p \${PREFIX}/tmp/igv -b \${PREFIX}/bam_list3.txt -i \${PREFIX}/candidate_disc_filtered_cns_high_confident_post_filtering_somatic.txt  --ref ${REF} -e 1000 -n ${task.cpus} -o \${PREFIX}/tmp/igv/bamsnap_screenshot_somatic.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --gene -a ${GENE} -i \${PREFIX}/candidate_disc_filtered_cns_high_confident_post_filtering_somatic.txt  -n ${task.cpus} -o \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering_somatic_with_gene.txt

singularity exec ${xtea_singularity_image} python ${XTEA_PATH}/xtea/x_TEA_main.py --gVCF -i \${PREFIX}/candidate_disc_filtered_cns.txt.high_confident.post_filtering_somatic_with_gene.txt  -o \${PREFIX} -b \${BAM_LIST} --ref ${REF} --rtype 1

# ========================================================================================================================


  """

} 
