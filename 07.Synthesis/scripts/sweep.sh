#!/usr/bin/env bash
# Usage: sweep.sh <soc|accel> <mesh> <low_ps> <high_ps> [step_ps]
# Smallest clock period at which the whole system, or the accelerator alone, meets timing with
# elements of 8 bits, by bisection. low is a period expected to fail and high one expected to close;
# a wrong guess only costs more attempts. Each attempt is a synthesis from scratch, kept in
# build/syn/runs so that a second call resumes, and done again if the RTL or the scripts changed.
# The best run that closes and the next one that does not are copied to 07.Synthesis/runs, with the
# list of attempts.
set -euo pipefail

what="$1"
mesh="$2"
low="$3"
high="$4"
step="${5:-50}"
work=build/syn/runs
out=07.Synthesis/runs
name="${what}_n$mesh"
list="$out/sweep_$name.md"

slack_of() { grep -m1 'Slack:=' "$work/${name}_p$1/timing.rpt" | awk '{print $2}'; }

fresh() {
  [[ -f "$1" && -z "$(find 04.RTL 07.Synthesis/rtl 07.Synthesis/constraints \
    07.Synthesis/scripts/syn_soc.tcl -type f -newer "$1" -print -quit)" ]]
}

attempt() {
  if ! fresh "$work/${name}_p$1/genus.log"; then
    make --no-print-directory "syn-$what" ARRAY_SIZE="$mesh" DATA_WIDTH=8 SYN_EFFORT=medium \
      SYN_PERIOD="$(awk "BEGIN { printf \"%.3f\", $1 / 1000 }")" SYN_OUT="$work"
  fi
  local slack
  slack="$(slack_of "$1" || true)"
  [[ "$slack" =~ ^-?[0-9]+$ ]] || { echo "SWEEP FAIL: no slack for $name at $1 ps"; exit 1; }
  echo "SWEEP $name period=$1 slack=$slack"
}

closes() { (($(slack_of "$1") >= 0)); }

attempt "$high"
until closes "$high"; do
  low="$high"
  high=$((high + 4 * step))
  attempt "$high"
done

while :; do
  while ((high - low > step)); do
    mid=$(((low + high) / 2 / step * step))
    ((mid > low)) || mid=$((low + step))
    attempt "$mid"
    if closes "$mid"; then high="$mid"; else low="$mid"; fi
  done
  attempt "$low"
  closes "$low" || break
  high="$low"
  low=$((low - 4 * step))
done

rm -rf "$out/${name}_p"*
cp -r "$work/${name}_p$high" "$work/${name}_p$low" "$out/"
{
  echo "# Períodos tentados: $([[ $what == soc ]] && echo "sistema completo" || echo "acelerador sozinho"), malha $mesh × $mesh"
  echo
  echo "| Período (ps) | Folga (ps) | Área total (µm²) |"
  echo "|---|---|---|"
  for d in $(ls -d "$work/${name}_p"* | sort -V); do
    p="${d##*_p}"
    echo "| $p | $(slack_of "$p") | $(awk '/^(soc_syn|accel)_top/ { print $NF == "(D)" ? $(NF-2) : $NF; exit }' "$d/area.rpt") |"
  done
} > "$list"
echo "SWEEP OK: $name closes at $high ps (slack $(slack_of "$high")), fails at $low ps (slack $(slack_of "$low"))"
