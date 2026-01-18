process download_references_and_images {
  //errorStrategy 'ignore' // Ignore errors
  tag "download"

  //publishDir "${params.outdir}/${sample_id}/normal_only/", mode: 'symlink'


output:
   path 'xTea' , emit: xTea_git ,  optional: true
   path 'rep_lib_annotation' , emit: rep_lib , optional: true

   //path("GRCh38.primary_assembly.genome.fa"), emit: REF , optional: true
   //path("gencode.v33.primary_assembly.annotation.gff3"), emit: GENE,  optional: true   

   path("GRCh38.primary_assembly.genome.fa"), emit: REF , optional: true
   path("gencode.v48.primary_assembly.annotation.gff3"), emit: GENE,  optional: true
   
   //path("GRCh38.p13.genome.fa"), emit: REF , optional: true
   //path("gencode.v33.chr_patch_hapl_scaff.annotation.gff3"), emit: GENE,  optional: true


   path("xtea_0.1.9.sif"), emit:xtea_image ,  optional: true   

script:

  """
  # Enable error handling but continue the script on failure
  set +e


  #1. short reads (Illumina and Linked-Reads)
	#1.1 latest version
  git clone https://github.com/parklab/xTea.git


  # https://www.gencodegenes.org/human/release_33.html
  # pre-processed repeat library used by xTea (this library is used for both short and long reads)
  wget https://github.com/parklab/xTea/raw/master/rep_lib_annotation.tar.gz
  
  mkdir -p rep_lib_annotation
  tar -zxvf rep_lib_annotation.tar.gz -C rep_lib_annotation
 

 

  # Gene annotation files are downloaded from GENCODE. Decompressed gff3 files are required.  
  
  # For GRCh38 (or hg38), gff3 files are downloaded and decompressed from
   # https://www.gencodegenes.org/human/release_33.html 
  
  	# Genome sequence, primary assembly (GRCh38) : PRI
  	# Nucleotide sequence of the GRCh38 primary genome assembly (chromosomes and scaffolds)
  	 #wget https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_33/GRCh38.primary_assembly.genome.fa.gz
	 #gunzip GRCh38.primary_assembly.genome.fa.gz

  	# Comprehensive gene annotation : PRI
  	 #wget https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_33/gencode.v33.primary_assembly.annotation.gff3.gz
         #gunzip gencode.v33.primary_assembly.annotation.gff3.gz


    # LATEST RELEASE (CURRENT)

    # https://www.gencodegenes.org/human/ Release 48 (GRCh38.p14)
    # Nucleotide sequence of the GRCh38 primary genome assembly (chromosomes and scaffolds)
    	 wget https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_48/GRCh38.primary_assembly.genome.fa.gz
    	 gunzip GRCh38.primary_assembly.genome.fa.gz

    # Comprehensive gene annotation : PRI
    	wget https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_48/gencode.v48.primary_assembly.annotation.gff3.gz
    	gunzip gencode.v48.primary_assembly.annotation.gff3.gz    

	
    # Hmm Same result ...Checking VERY LOW IDs with new - read-bam-identification approach
    #wget https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_33/GRCh38.p13.genome.fa.gz
    #gunzip GRCh38.p13.genome.fa.gz

    #wget https://ftp.ebi.ac.uk/pub/databases/gencode/Gencode_human/release_33/gencode.v33.chr_patch_hapl_scaff.annotation.gff3.gz
    #gunzip gencode.v33.chr_patch_hapl_scaff.annotation.gff3.gz 	

  module load singularity 
  # Download xtea singualrity image :  alexandertho / xtea
  singularity pull docker://quay.io/alexandertho/xtea:0.1.9 

  """

} 

