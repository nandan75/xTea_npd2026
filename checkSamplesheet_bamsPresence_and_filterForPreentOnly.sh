#!/bin/bash

samplesheet="/scratch/ew19/nandan/datasets/reprocessed_data_from_Angela/030725_NB_redux_processing/samplesheet_NB_set2_antiSomatic.csv"
output_valid="/scratch/ew19/nandan/datasets/reprocessed_data_from_Angela/030725_NB_redux_processing/samplesheet_NB_set2_antiSomatic_presentFiles.csv"

# Copy header to output
head -n 1 "$samplesheet" > "$output_valid"

# Process each sample line
tail -n +2 "$samplesheet" | while IFS=',' read -r sample_id tumor_path normal_path tumor_bai_path normal_bai_path purity
do
    missing_files=()

    for file in "$tumor_path" "$normal_path" "$tumor_bai_path" "$normal_bai_path"
    do
        if [ ! -f "$file" ]; then
            missing_files+=("$file")
        fi
    done

    if [ ${#missing_files[@]} -eq 0 ]; then
        # All files exist, write to valid CSV
        echo "$sample_id,$tumor_path,$normal_path,$tumor_bai_path,$normal_bai_path,$purity" >> "$output_valid"
    else
        # Report missing files
        echo "Missing file(s) for sample $sample_id:"
        for f in "${missing_files[@]}"; do
            echo "  -> $f"
        done
    fi
done

