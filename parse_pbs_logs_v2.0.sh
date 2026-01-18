#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

out="xtea_task_resources_raw.tsv"
echo -e "file\ttask\tMemory_Used\tWalltime_Used\tService_Units" > "$out"

for f in work/*/*/.command.log; do
  mem=""; wt=""; su=""; ex=""
  while IFS= read -r line; do
    case "$line" in
      *"Exit Status:"*)   ex=$(sed -E 's/.*Exit Status:[[:space:]]*([0-9]+).*/\1/' <<<"$line");;
      *"Memory Used:"*)   mem=$(sed -E 's/.*Memory Used:[[:space:]]*//'                 <<<"$line");;
      *"Walltime Used:"*) wt=$(sed -E 's/.*Walltime Used:[[:space:]]*//'                <<<"$line");;
      *"Service Units:"*) su=$(sed -E 's/.*Service Units:[[:space:]]*//'                <<<"$line");;
    esac
  done < "$f"

  if [[ "${ex:-}" == "0" ]]; then
    task=$(basename "$(dirname "$f")")
    printf "%s\t%s\t%s\t%s\t%s\n" "$f" "$task" "$mem" "$wt" "$su" >> "$out"
  fi
done

echo "Wrote $out"

