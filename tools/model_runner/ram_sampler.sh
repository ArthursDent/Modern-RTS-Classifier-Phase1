#!/usr/bin/env bash
# Append "epoch used_MB available_MB swap_used_MB load1" every INTERVAL s (default 20) to the file in $1.
# Summarize with: bash tools/model_runner/ram_sampler.sh --summary FILE
if [ "${1:-}" = "--summary" ]; then
  awk '{if($2>u)u=$2; if(m==""||$3<m)m=$3; if($4+0>s+0)s=$4; if($5>l)l=$5; n++} END{s+=0; print "peak_used_MB",u,"min_available_MB",m,"peak_swap_used_MB",s,"peak_load1",l,"samples",n}' "$2"
  exit 0
fi
OUT="${1:?usage: ram_sampler.sh OUTFILE}"
while true; do
  echo "$(date +%s) $(free -m | awk '/^Mem:/{u=$3;a=$7} /^Swap:/{s=$3} END{s+=0; print u,a,s}') $(cut -d' ' -f1 /proc/loadavg)" >> "$OUT"
  sleep "${INTERVAL:-20}"
done
