#!/usr/bin/env bash
# Usage: run_all.sh <out dir>
# Every check of the project in sequence, one log per step, and the verdict of each step repeated
# at the end. A step that fails does not stop the others, but the whole run then fails.
set -uo pipefail

out="$1"
mkdir -p "$out"
summary="$out/summary.txt"
: > "$summary"
bad=0

step() {
  local name="$1"
  shift
  local log="$out/$name.log"
  local rc=0
  local status="OK    "
  local start
  local verdict
  start=$(date +%s)
  echo ">> $name: make $*"
  make --no-print-directory "$@" > "$log" 2>&1 < /dev/null || rc=$?
  verdict=$(grep -E '^(SIM (PASS|FAIL|BLOCKED)|ELAB (OK|FAIL)|REGRESS|COV MERGE)' "$log" | tail -n 1)
  if [[ $rc -ne 0 ]]; then
    status="FALHOU"
    bad=$((bad + 1))
  fi
  printf '%s  %-14s %5ds  %s\n' "$status" "$name" "$(($(date +%s) - start))" \
    "${verdict:-no verdict, see $log}" | tee -a "$summary"
}

step check check
step uvm_smoke sim-smoke
step unit_system sim-unit-all
step unit_cpu sim-cpu
step unit_accel sim-accel-tb
step unit_dma sim-dma
step uvm_accel regress-accel
step uvm_system regress REGRESS_TB=soc REGRESS_OUT=build/regress_soc
step uvm_subsystem regress REGRESS_TB=subsys REGRESS_OUT=build/regress_subsys
step coverage cov-merge REGRESS_OUT=build/regress_soc

echo
echo "==== Resumo ===="
cat "$summary"
echo "ALL: $(grep -c '^OK' "$summary") etapa(s) ok, $bad com falha (logs em $out)"
[[ $bad -eq 0 ]]
