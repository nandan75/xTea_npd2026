#!/usr/bin/env bash

# Print header
echo -e "SampleID\tProcess\tHashID\tJobID\tExitStatus\tServiceUnits\tNCPUsUsed\tCPUTimeUsed\tMemoryUsed\tWalltimeUsed"

# Temporary file to collect data before sorting
tempfile=$(mktemp)

for log in work/*/*/.command.log; do
    [ -f "$log" ] || continue

    workdir=$(dirname "$log")
    hashid=$(basename "$workdir")

    proc_name="unknown"
    sample_id="unknown"

    # Try extracting from `.command.run` using '### name:'
    if [ -f "$workdir/.command.run" ]; then
        full_line=$(grep -oP "### name: '\K[^']+" "$workdir/.command.run")

        if [ -n "$full_line" ]; then
            proc_name=$(echo "$full_line" | sed -E "s/\s*\(([^)]+)\)//")  # process name
            sample_id=$(echo "$full_line" | grep -oP '\(\K[^)]+')         # sample ID
        fi
    fi

    [ -z "$proc_name" ] && proc_name="unknown"
    [ -z "$sample_id" ] && sample_id="unknown"

    # Extract PBS job resource usage
    usage=$(awk '/Resource Usage on/,/^=+$/ {print}' "$log")

    jobid=$(echo "$usage" | grep -Po 'Job Id:\s*\K\S+')
    exit_status=$(echo "$usage" | grep -Po 'Exit Status:\s*\K\d+')
    service_units=$(echo "$usage" | grep -Po 'Service Units:\s*\K[\d.]+')
    ncpus_used=$(echo "$usage" | grep -Po 'NCPUs Used:\s*\K\d+')
    cpu_time=$(echo "$usage" | grep -Po 'CPU Time Used:\s*\K[\d:]+')
    mem_used=$(echo "$usage" | grep -Po 'Memory Used:\s*\K[\d.]+GB')
    walltime_used=$(echo "$usage" | grep -Po 'Walltime Used:\s*\K[\d:]+')

    # Output row to tempfile
    echo -e "${sample_id}\t${proc_name}\t${hashid}\t${jobid}\t${exit_status}\t${service_units}\t${ncpus_used}\t${cpu_time}\t${mem_used}\t${walltime_used}" >> "$tempfile"
done

# Sort: first by SampleID, then by JobID (which usually reflects completion order)
sort -k1,1 -k4,4 "$tempfile"

# Clean up
rm "$tempfile"

