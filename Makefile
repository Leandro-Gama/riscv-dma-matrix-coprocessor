# Entry point for the whole flow. Runs inside WSL (cademics-cepedi) from the repo root.
# All paths are relative: the absolute path of the repo contains spaces.

SHELL := /bin/bash

PYTHON      ?= python3
VERIBLE_DIR ?= /opt/verible/bin
XRUN        ?= xrun
SEED        ?= 1
EXTRA       ?=
TEST        ?=
UNIT_TOP    ?= tb_axil_port_loop

TB          ?= soc
ARRAY_SIZE  ?= 4
DATA_WIDTH  ?= 8
NUM_OPS     ?=
COV         ?= 0
WAVES       ?= 0
FAULT       ?=
EXPECT      ?= pass
BUG         ?=

BUILD       := build
SCRIPTS     := 05.Verification/common/scripts
COMMON_DIR  := 05.Verification/common
SMOKE_DIR   := 05.Verification/env_smoke
SMOKE_BUILD := $(BUILD)/env_smoke
UNIT_DIR    := 05.Verification/unit/soc
UNIT_BUILD  := $(BUILD)/unit_soc
UNIT_TOPS   := tb_axil_port_loop tb_mem_data tb_mem_instr tb_axil_arbiter tb_axil_xbar tb_accel_adapter \
  tb_cpu_model tb_accel_link

SYN_DIR     := 07.Synthesis
GENUS       ?= genus
SYN_TOP     ?= soc_axil_xbar
SYN_RUN     ?= xbar_2ns
SYN_PERIOD  ?= 2.0
SYN_PARAMS  ?=
SYN_EFFORT  ?= medium

# UVM 1.2: plain -uvm loads the 1.1d library of this Xcelium release.
XRUN_FLAGS  := -uvm -uvmhome CDNS-1.2 -access +rwc -timescale 1ns/1ps

SMOKE_TEST  := $(or $(TEST),env_smoke_test)

# UVM environment of the system: one build directory per harness, mesh and data width.
UVM_TEST    := $(or $(TEST),mm_smoke_test)
UVM_F_subsys   := 05.Verification/subsys/subsys.f
UVM_TOP_subsys := tb_subsys
UVM_F_soc      := 05.Verification/soc/sim/soc.f
UVM_TOP_soc    := tb_soc
FW_SRC      := 05.Verification/soc/firmware/mm_fw.S
FW_HEX      := 05.Verification/soc/firmware/mm_fw.hex
UVM_PLUS_soc   := +MM_FW=../../../$(FW_HEX)
# BUG=<mutant> builds a modified copy of one RTL file in its own build directory.
UVM_BUILD   := $(BUILD)/uvm/$(TB)_s$(ARRAY_SIZE)_w$(DATA_WIDTH)$(if $(BUG),_bug_$(BUG))
UVM_LOG     := $(UVM_TEST)_s$(SEED).log
UVM_DEFS    := +define+MM_ARRAY_SIZE=$(ARRAY_SIZE) +define+MM_DATA_WIDTH=$(DATA_WIDTH)
UVM_FLIST   := $(if $(BUG),mutant.f,../../../$(UVM_F_$(TB)))
UVM_ARGS    := $(XRUN_FLAGS) -F $(UVM_FLIST) -top $(UVM_TOP_$(TB)) $(UVM_DEFS)
UVM_RUN     := +UVM_TESTNAME=$(UVM_TEST) -svseed $(SEED) $(UVM_PLUS_$(TB)) \
  $(if $(NUM_OPS),+NUM_OPS=$(NUM_OPS)) $(if $(FAULT),+FAULT=$(FAULT)) \
  $(if $(filter 1,$(COV)),+MM_COV -coverage functional -covoverwrite -covworkdir cov_work \
    -covtest $(UVM_TEST)_s$(SEED)) \
  $(if $(filter 1,$(WAVES)),-input ../../../05.Verification/soc/sim/waves.tcl)

# UVM environment of the accelerator alone: one mesh (N) and element width (DW) per run.
N           ?= 2
DW          ?= 8
SEEDS       ?= 1 2
PLUSARGS    ?=
ACCEL_TEST  := $(or $(TEST),accel_smoke_test)
ACCEL_TESTS := accel_smoke_test accel_directed_test accel_rand_test accel_err_test
ACCEL_DIR   := 05.Verification/unit/accel_uvm
ACCEL_BUILD := $(BUILD)/accel_uvm/n$(N)_w$(DW)
ACCEL_FLAGS := $(XRUN_FLAGS) -F ../../../$(ACCEL_DIR)/accel_uvm.f -top tb_accel_uvm \
  -define ACCEL_N=$(N) -define ACCEL_DW=$(DW)

# Code and functional coverage of the accelerator runs. Only the merge and the reports need IMC.
IMC         ?= imc
COV_WORK    := $(BUILD)/cov_work
COV_MERGED  := $(BUILD)/cov_merged/accel
COV_REPORT  := $(BUILD)/cov_report
COV_FLAGS   := -coverage all -covfile ../../../$(ACCEL_DIR)/accel_cov.ccf \
  -covworkdir ../../cov_work -covscope accel_n$(N)_w$(DW) -covoverwrite
RUN         ?= $(COV_MERGED)

# Directed testbenches of the block owners, run on Xcelium with the verdict taken from the log.
TEAM_BUILD  := $(BUILD)/team

# The files of the System must be clean; the blocks of the other owners are linted and reported,
# without failing the check, because only their owners change them.
LINT_DIRS := 04.RTL/common 04.RTL/soc $(COMMON_DIR) $(SMOKE_DIR) $(UNIT_DIR) $(SYN_DIR)/rtl \
  05.Verification/models 05.Verification/soc 05.Verification/subsys
ACCEL_VIP := $(COMMON_DIR)/vip/axil
LINT_SRCS := $(shell find $(LINT_DIRS) -path $(ACCEL_VIP) -prune -o -name '*.sv' -print \
  2>/dev/null | sort)
LINT_TEAM := $(shell find 04.RTL/cpu 04.RTL/dma 04.RTL/accel $(ACCEL_VIP) $(ACCEL_DIR) \
  -name '*.sv' 2>/dev/null | sort)

.DEFAULT_GOAL := help

.PHONY: help all demo-run demo-wave demo-wave-tiling demo-uvm check uvm-elab-check test lint \
  fw fw-check elab-smoke sim-smoke elab-unit \
  cpu-selftest sim-unit sim-unit-all uvm-mutant uvm-elab uvm-elab-all uvm uvm-gui regress \
  sim-cpu cov-merge syn-one syn-soc syn-accel syn-system syn-sweep elab-accel sim-accel regress-accel sim-accel-tb sim-dma \
  cov-accel-merge cov-accel-report cov-accel-gui clean

help:
	@echo "Targets (run inside WSL from the repo root):"
	@echo "  all         every check and simulation of the list, with the verdicts repeated at the end"
	@echo "  demo-wave   one multiplication on SimVision with its five phases in view (mesh 4)"
	@echo "  demo-wave-tiling  the same multiplication split in blocks (mesh 2)"
	@echo "  demo-uvm    the six steps of the presentation of the UVM environment, STEP=1..6 SEED="
	@echo "  check       test + lint + fw-check + elab-smoke + elab-unit + uvm-elab-check (no license)"
	@echo "  test        Python unit tests of 03.Reference (stdlib unittest)"
	@echo "  lint        Verible lint of the RTL and the verification sources"
	@echo "  fw          assemble the test firmware into $(FW_HEX)"
	@echo "  fw-check    fail if $(FW_HEX) is not up to date with its source"
	@echo "  elab-smoke  elaborate the UVM smoke environment"
	@echo "  sim-smoke   simulate the UVM smoke test (needs license), TEST=$(SMOKE_TEST) SEED=$(SEED)"
	@echo "  elab-unit   elaborate every system unit testbench: $(UNIT_TOPS)"
	@echo "  sim-unit    simulate one unit testbench (needs license), UNIT_TOP=$(UNIT_TOP) EXTRA="
	@echo "  sim-unit-all simulate every unit testbench (needs license), SEED=$(SEED)"
	@echo "  sim-cpu     RTL core against the Python RV32I model, and its own directed testbench"
	@echo "  uvm-elab    elaborate the system UVM environment, TB=subsys|soc ARRAY_SIZE= DATA_WIDTH="
	@echo "  uvm-elab-all elaborate it for ARRAY_SIZE 2, 4 and 8 (TB=$(TB) DATA_WIDTH=$(DATA_WIDTH))"
	@echo "  uvm         run one test of the system environment (needs license):"
	@echo "              TB=$(TB) TEST=$(UVM_TEST) SEED=$(SEED) ARRAY_SIZE=$(ARRAY_SIZE) DATA_WIDTH=$(DATA_WIDTH)"
	@echo "              NUM_OPS= COV=0|1 WAVES=0|1 FAULT= BUG= EXPECT=pass|fail EXTRA="
	@echo "  uvm-gui     SimVision on the waves of the last WAVES=1 run of TB= ARRAY_SIZE= DATA_WIDTH="
	@echo "  regress     every line of 05.Verification/soc/sim/tests.list on MESHES=$(MESHES), TB=$(REGRESS_TB)"
	@echo "  cov-merge   functional coverage of all passing runs, per configuration"
	@echo "  elab-accel  elaborate the accelerator UVM environment, N=$(N) DW=$(DW)"
	@echo "  sim-accel   accelerator UVM test with coverage, TEST=$(ACCEL_TEST) SEED= N= DW= PLUSARGS="
	@echo "  regress-accel  4 accelerator tests x 9 configurations x SEEDS=\"$(SEEDS)\""
	@echo "  sim-accel-tb   directed testbench of the accelerator, 3 meshes x 3 widths"
	@echo "  sim-dma     directed testbench of DMA + memory + accelerator, 3 meshes x 3 widths"
	@echo "  cov-accel-merge, cov-accel-report, cov-accel-gui   accelerator coverage (need IMC)"
	@echo "  syn-one     synthesise one block in Genus, SYN_TOP= SYN_RUN= SYN_PERIOD= SYN_PARAMS= SYN_EFFORT="
	@echo "  syn-soc     synthesise the whole system, ARRAY_SIZE= SYN_PERIOD=<ns>"
	@echo "  syn-accel   synthesise the accelerator alone, ARRAY_SIZE= SYN_PERIOD=<ns>"
	@echo "  syn-sweep   smallest period, SYN_WHAT=soc|accel ARRAY_SIZE= SWEEP_LOW=<ps> SWEEP_HIGH= SWEEP_STEP="
	@echo "  clean       remove $(BUILD)/"

check: test lint fw-check elab-smoke elab-unit uvm-elab-check

# Both harnesses of the system environment, on the middle mesh.
uvm-elab-check:
	@$(MAKE) --no-print-directory uvm-elab TB=subsys ARRAY_SIZE=4 DATA_WIDTH=8 BUG=
	@$(MAKE) --no-print-directory uvm-elab TB=soc ARRAY_SIZE=4 DATA_WIDTH=8 BUG=

test:
	$(PYTHON) -m unittest discover -s 03.Reference -t 03.Reference -p 'test_*.py'

lint:
	@if [ -z "$(LINT_SRCS)" ]; then echo "LINT: no sources"; exit 0; fi
	$(VERIBLE_DIR)/verible-verilog-lint --rules_config=.rules.verible_lint $(LINT_SRCS)
	@echo "LINT OK: $(words $(LINT_SRCS)) file(s)"
	@n=$$($(VERIBLE_DIR)/verible-verilog-lint --rules_config=.rules.verible_lint $(LINT_TEAM) \
	  2>&1 | grep -c '\.sv:' || true); \
	echo "LINT (other blocks, report only): $$n finding(s) in $(words $(LINT_TEAM)) file(s)"

fw:
	$(PYTHON) 03.Reference/tools/rv32i_asm.py $(FW_SRC) -o $(FW_HEX)

fw-check:
	$(PYTHON) 03.Reference/tools/rv32i_asm.py $(FW_SRC) -o $(FW_HEX) --check

# Logs are removed first and the xrun exit code is checked, so a stale log never yields a pass.
elab-smoke:
	@mkdir -p $(SMOKE_BUILD) && rm -f $(SMOKE_BUILD)/elab.log
	rc=0; (cd $(SMOKE_BUILD) && $(XRUN) $(XRUN_FLAGS) -elaborate -F ../../$(SMOKE_DIR)/env_smoke.f \
	  -top tb_env_smoke -l elab.log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/elab_check.sh $(SMOKE_BUILD)/elab.log $$rc

sim-smoke:
	@mkdir -p $(SMOKE_BUILD) && rm -f $(SMOKE_BUILD)/$(SMOKE_TEST)_s$(SEED).log
	rc=0; (cd $(SMOKE_BUILD) && $(XRUN) $(XRUN_FLAGS) -F ../../$(SMOKE_DIR)/env_smoke.f -top tb_env_smoke \
	  +UVM_TESTNAME=$(SMOKE_TEST) -svseed $(SEED) -l $(SMOKE_TEST)_s$(SEED).log > /dev/null) \
	  || rc=$$?; \
	bash $(SCRIPTS)/uvm_verdict.sh $(SMOKE_BUILD)/$(SMOKE_TEST)_s$(SEED).log $$rc

elab-unit:
	@mkdir -p $(UNIT_BUILD)
	@set -e; for top in $(UNIT_TOPS); do \
	  rm -f $(UNIT_BUILD)/elab_$${top}.log; \
	  rc=0; (cd $(UNIT_BUILD) && $(XRUN) $(XRUN_FLAGS) -elaborate -F ../../$(UNIT_DIR)/unit_soc.f \
	    -top $${top} -l elab_$${top}.log > /dev/null) || rc=$$?; \
	  bash $(SCRIPTS)/elab_check.sh $(UNIT_BUILD)/elab_$${top}.log $$rc; \
	done

# Programs and expected state of tb_cpu_model, from the Python reference model.
cpu-selftest:
	@$(PYTHON) 03.Reference/tools/cpu_selftest.py --out $(UNIT_BUILD)

sim-unit: cpu-selftest
	@mkdir -p $(UNIT_BUILD) && rm -f $(UNIT_BUILD)/$(UNIT_TOP)_s$(SEED).log
	rc=0; (cd $(UNIT_BUILD) && $(XRUN) $(XRUN_FLAGS) -F ../../$(UNIT_DIR)/unit_soc.f -top $(UNIT_TOP) \
	  -svseed $(SEED) $(EXTRA) -l $(UNIT_TOP)_s$(SEED).log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/sv_verdict.sh $(UNIT_BUILD)/$(UNIT_TOP)_s$(SEED).log $$rc

sim-unit-all: cpu-selftest
	@mkdir -p $(UNIT_BUILD)
	@set -e; for top in $(UNIT_TOPS); do \
	  rm -f $(UNIT_BUILD)/$${top}_s$(SEED).log; \
	  rc=0; (cd $(UNIT_BUILD) && $(XRUN) $(XRUN_FLAGS) -F ../../$(UNIT_DIR)/unit_soc.f -top $${top} \
	    -svseed $(SEED) -l $${top}_s$(SEED).log > /dev/null) || rc=$$?; \
	  bash $(SCRIPTS)/sv_verdict.sh $(UNIT_BUILD)/$${top}_s$(SEED).log $$rc; \
	done

# The RTL core on the same two programs as the model, then the directed testbench of its owner.
CPU_BUILD   := $(BUILD)/unit_cpu
CPU_RTL     := $(addprefix ../../04.RTL/cpu/,cpu_alu.sv cpu_immediate_generator.sv \
  cpu_register_file.sv cpu_control_unit.sv cpu_core.sv cpu_axi_master.sv cpu_top.sv)

sim-cpu:
	@mkdir -p $(CPU_BUILD) && rm -f $(CPU_BUILD)/tb_cpu_rtl.log $(CPU_BUILD)/tb_cpu_top.log
	@$(PYTHON) 03.Reference/tools/cpu_selftest.py --out $(CPU_BUILD)
	rc=0; (cd $(CPU_BUILD) && $(XRUN) -sv -timescale 1ns/1ps -access +rwc -F ../../$(UNIT_DIR)/unit_cpu.f \
	  -top tb_cpu_model -l tb_cpu_rtl.log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/sv_verdict.sh $(CPU_BUILD)/tb_cpu_rtl.log $$rc
	@cd $(CPU_BUILD) && if $(XRUN) -sv -timescale 1ns/1ps ../../04.RTL/common/soc_pkg.sv $(CPU_RTL) \
	  ../../tb_cpu_top.sv -top tb_cpu_top -l tb_cpu_top.log > /dev/null \
	  && grep -q 'CPU TEST PASSED!' tb_cpu_top.log && ! grep -qE '\*[EF],' tb_cpu_top.log; \
	then echo "SIM PASS: tb_cpu_top ($(CPU_BUILD)/tb_cpu_top.log)"; \
	else echo "SIM FAIL: tb_cpu_top ($(CPU_BUILD)/tb_cpu_top.log)"; exit 1; fi

uvm-mutant:
	@mkdir -p $(UVM_BUILD)
	@$(if $(BUG),$(PYTHON) 03.Reference/tools/make_mutant.py --bug $(BUG) --filelist $(UVM_F_$(TB)) \
	  --out $(UVM_BUILD),true)

uvm-elab: uvm-mutant
	@mkdir -p $(UVM_BUILD) && rm -f $(UVM_BUILD)/elab.log
	rc=0; (cd $(UVM_BUILD) && $(XRUN) $(UVM_ARGS) $(if $(FRESH),-clean) -elaborate -l elab.log \
	  > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/elab_check.sh $(UVM_BUILD)/elab.log $$rc

uvm-elab-all:
	@set -e; for s in 2 4 8; do $(MAKE) --no-print-directory uvm-elab ARRAY_SIZE=$$s; done

# The golden vectors are regenerated each run: a few milliseconds, and never stale.
uvm: uvm-mutant
	@mkdir -p $(UVM_BUILD) && rm -f $(UVM_BUILD)/$(UVM_LOG)
	@$(PYTHON) 03.Reference/tools/generate_dma_vectors.py --output $(UVM_BUILD)/vectors > /dev/null
	rc=0; (cd $(UVM_BUILD) && MM_TOP=$(UVM_TOP_$(TB)) $(XRUN) $(UVM_ARGS) $(UVM_RUN) $(EXTRA) \
	  -l $(UVM_LOG) > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/test_verdict.sh $(UVM_BUILD)/$(UVM_LOG) $$rc $(EXPECT)

# Opens SimVision on the waves of the last run made with WAVES=1 in this configuration.
uvm-gui:
	cd $(UVM_BUILD) && MM_TOP=$(UVM_TOP_$(TB)) simvision \
	  -input ../../../05.Verification/soc/sim/sv_view.tcl &

# The live demonstration: one multiplication, recorded and opened with the five phases in view.
# The probe in the harness prints when each phase began, and the view puts its markers there. It
# has its own build directory, so that a demonstration never replaces a log of the regression.
DEMO_SIZE   ?= 4
DEMO_BUILD   = $(BUILD)/demo/soc_s$(DEMO_SIZE)
DEMO_CONFIG  = TB=soc ARRAY_SIZE=$(DEMO_SIZE) DATA_WIDTH=8 BUG= UVM_BUILD=$(DEMO_BUILD)

demo-run:
	@$(MAKE) --no-print-directory uvm $(DEMO_CONFIG) TEST=mm_demo_test SEED=1 WAVES=1 FAULT=

demo-wave: demo-run
	(cd $(DEMO_BUILD) && exec env MESH=$(DEMO_SIZE) \
	  $$(sed -n 's/^\[MM_PHASE_TIMES\] //p' mm_demo_test_s1.log | head -n 1) \
	  simvision -input ../../../05.Verification/soc/sim/demo_view.tcl) > /dev/null 2>&1 &

demo-wave-tiling:
	@$(MAKE) --no-print-directory demo-wave DEMO_SIZE=2

# The six steps of the presentation of the UVM environment. Step 3 takes any SEED.
DEMO_STEP_1 := uvm-elab FRESH=1
DEMO_STEP_2 := uvm TEST=mm_smoke_test SEED=1
DEMO_STEP_3 := uvm TEST=mm_rand_test SEED=$(SEED)
DEMO_STEP_4 := uvm TEST=mm_tiling_test SEED=1 COV=1
DEMO_STEP_5 := demo-wave
DEMO_STEP_6 := uvm TEST=mm_fault_test SEED=1 FAULT=fw_dim_k EXPECT=fail
DEMO_SHOW_2 := MM_SB
DEMO_SHOW_3 := MM_SB
DEMO_SHOW_4 := MM_COV_SUMMARY
DEMO_SHOW_6 := MM_SB_MISMATCH
DEMO_LOG_2  := mm_smoke_test_s1.log
DEMO_LOG_3  := mm_rand_test_s$(SEED).log
DEMO_LOG_4  := mm_tiling_test_s1.log
DEMO_LOG_6  := mm_fault_test_s1.log

demo-uvm:
	@test -n "$(DEMO_STEP_$(STEP))" || { echo "demo-uvm: STEP=1 build, 2 directed test," \
	  "3 random test (SEED=), 4 coverage, 5 waves, 6 injected fault"; exit 1; }
	@echo ">> make $(DEMO_STEP_$(STEP))"
	@set -o pipefail; $(MAKE) --no-print-directory $(DEMO_STEP_$(STEP)) \
	  $(if $(filter 5,$(STEP)),,$(DEMO_CONFIG)) | grep -E '^(SIM|ELAB)'
	@$(if $(DEMO_LOG_$(STEP)),grep -h '$(DEMO_SHOW_$(STEP))' \
	  $(DEMO_BUILD)/$(DEMO_LOG_$(STEP)) | head -n 12,true)

# Everything from one command, with the verdict of each step repeated at the end.
all:
	@bash $(SCRIPTS)/run_all.sh $(BUILD)/all

# Every line of tests.list on every mesh, with coverage; then the coverage of all passing runs.
REGRESS_TB  ?= soc
MESHES      ?= 2 4 8
REGRESS_OUT := $(BUILD)/regress

regress:
	bash $(SCRIPTS)/regress.sh 05.Verification/soc/sim/tests.list $(REGRESS_TB) $(REGRESS_OUT) \
	  $(MESHES)

cov-merge:
	$(PYTHON) 03.Reference/tools/cov_merge.py $(BUILD)/uvm --out $(REGRESS_OUT)/coverage.md

# The library is not in the repository: 07.Synthesis/lib/ points at a local copy of gsclib045.
syn-one:
	@mkdir -p $(BUILD)/syn && rm -rf $(SYN_DIR)/runs/$(SYN_RUN)
	SYN_TOP=$(SYN_TOP) SYN_RUN=$(SYN_RUN) SYN_PERIOD=$(SYN_PERIOD) SYN_PARAMS='$(SYN_PARAMS)' \
	  SYN_EFFORT=$(SYN_EFFORT) $(GENUS) -no_gui -overwrite -batch \
	  -f $(SYN_DIR)/scripts/syn_block.tcl -log $(BUILD)/syn/$(SYN_RUN) > /dev/null < /dev/null
	@bash $(SCRIPTS)/syn_verdict.sh $(SYN_DIR)/runs/$(SYN_RUN) $(BUILD)/syn/$(SYN_RUN).log

# The whole system, or the accelerator alone. The memories are 256 bytes each: at the real depth their
# flip-flops would hide every other block.
SYN_OUT     ?= $(BUILD)/syn/runs
SYN_WHAT    ?= soc
SYN_TOP_soc   := soc_syn_top
SYN_TOP_accel := accel_top
SYN_PAR_soc    = {ARRAY_SIZE $(ARRAY_SIZE)} {DATA_WIDTH $(DATA_WIDTH)} {DMEM_BYTES 256} {IMEM_BYTES 256}
SYN_PAR_accel  = {N $(ARRAY_SIZE)} {DATA_WIDTH $(DATA_WIDTH)}
SYN_PS         = $(shell awk 'BEGIN { printf "%.0f", $(SYN_PERIOD) * 1000 }')
SYN_NAME       = $(SYN_WHAT)_n$(ARRAY_SIZE)_p$(SYN_PS)

syn-soc syn-accel:
	@$(MAKE) --no-print-directory syn-system SYN_WHAT=$(@:syn-%=%)

syn-system:
	@mkdir -p $(BUILD)/syn $(SYN_OUT) && rm -rf $(SYN_OUT)/$(SYN_NAME)
	-@SYN_TOP=$(SYN_TOP_$(SYN_WHAT)) SYN_RUN=$(SYN_NAME) SYN_OUT=$(SYN_OUT) SYN_PERIOD=$(SYN_PERIOD) \
	  SYN_PARAMS='$(SYN_PAR_$(SYN_WHAT))' SYN_EFFORT=$(SYN_EFFORT) \
	  $(GENUS) -no_gui -overwrite -batch -f $(SYN_DIR)/scripts/syn_soc.tcl \
	  -log $(BUILD)/syn/$(SYN_NAME) > /dev/null < /dev/null
	@grep -q '^RESUMO_SINTESE $(SYN_NAME) ' $(BUILD)/syn/$(SYN_NAME).log || \
	  { echo "SYN FAIL: $(SYN_NAME) stopped before its last report"; exit 1; }
	@bash $(SCRIPTS)/syn_verdict.sh $(SYN_OUT)/$(SYN_NAME) $(BUILD)/syn/$(SYN_NAME).log
# The license server address stays out of the versioned log.
	@grep -v 'Lic search path' $(BUILD)/syn/$(SYN_NAME).log > $(SYN_OUT)/$(SYN_NAME)/genus.log

# Bisection of the period of one mesh between SWEEP_LOW (fails) and SWEEP_HIGH (closes), in ps.
SWEEP_LOW   ?= 2000
SWEEP_HIGH  ?= 4000
SWEEP_STEP  ?= 50

syn-sweep:
	bash $(SYN_DIR)/scripts/sweep.sh $(SYN_WHAT) $(ARRAY_SIZE) $(SWEEP_LOW) $(SWEEP_HIGH) $(SWEEP_STEP)

elab-accel:
	@mkdir -p $(ACCEL_BUILD) && rm -f $(ACCEL_BUILD)/elab.log
	rc=0; (cd $(ACCEL_BUILD) && $(XRUN) $(ACCEL_FLAGS) -elaborate -l elab.log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/elab_check.sh $(ACCEL_BUILD)/elab.log $$rc

sim-accel:
	@mkdir -p $(ACCEL_BUILD) && rm -f $(ACCEL_BUILD)/$(ACCEL_TEST)_s$(SEED).log
	rc=0; (cd $(ACCEL_BUILD) && $(XRUN) $(ACCEL_FLAGS) $(COV_FLAGS) \
	  -covtest $(ACCEL_TEST)_s$(SEED) +UVM_TESTNAME=$(ACCEL_TEST) -svseed $(SEED) $(PLUSARGS) \
	  -l $(ACCEL_TEST)_s$(SEED).log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/uvm_verdict.sh $(ACCEL_BUILD)/$(ACCEL_TEST)_s$(SEED).log $$rc

regress-accel:
	@fail=0; for n in 2 4 8; do for dw in 8 16 32; do for t in $(ACCEL_TESTS); do \
	  for s in $(SEEDS); do \
	    $(MAKE) --no-print-directory sim-accel N=$$n DW=$$dw TEST=$$t SEED=$$s || fail=$$((fail+1)); \
	  done; done; done; done; \
	echo "REGRESS ACCEL: $$fail falha(s)"; test $$fail -eq 0

sim-accel-tb:
	@mkdir -p $(TEAM_BUILD)/accel && rm -f $(TEAM_BUILD)/accel/accel_top_tb.log
	@$(PYTHON) 03.Reference/tools/generate_rtl_vectors.py --seed 2026 \
	  --output $(TEAM_BUILD)/accel/vectors > /dev/null
	rc=0; (cd $(TEAM_BUILD)/accel && $(XRUN) -sv -timescale 1ns/1ps -access +rwc \
	  ../../../04.RTL/common/axil_if.sv ../../../04.RTL/accel/accel_systolic.sv \
	  ../../../04.RTL/accel/accel_top.sv ../../../05.Verification/unit/accel_top_tb.sv \
	  -top accel_top_tb -l accel_top_tb.log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/sv_verdict.sh $(TEAM_BUILD)/accel/accel_top_tb.log $$rc

# The summary of this testbench can miss the last configuration, so any ERRO line also fails it.
sim-dma:
	@mkdir -p $(TEAM_BUILD)/dma && rm -f $(TEAM_BUILD)/dma/dma_subsys_tb.log
	@$(PYTHON) 03.Reference/tools/generate_dma_vectors.py --output $(TEAM_BUILD)/dma/vectors > /dev/null
	rc=0; (cd $(TEAM_BUILD)/dma && $(XRUN) -sv -timescale 1ns/1ps -access +rwc \
	  $$(sed 's|^|../../../|' ../../../05.Verification/unit/dma/dma_subsys.f) -top dma_subsys_tb \
	  -l dma_subsys_tb.log > /dev/null) || rc=$$?; \
	if grep -E '^ERRO|SVA:' $(TEAM_BUILD)/dma/dma_subsys_tb.log; then rc=1; fi; \
	bash $(SCRIPTS)/sv_verdict.sh $(TEAM_BUILD)/dma/dma_subsys_tb.log $$rc

# Union merge: the 9 configurations elaborate different models (N x N PEs, DW-sized bins).
cov-accel-merge:
	@runs=$$(find $(COV_WORK) -mindepth 2 -maxdepth 2 -type d 2>/dev/null | sort); \
	if [ -z "$$runs" ]; then echo "COV: no runs in $(COV_WORK) (run sim-accel or regress-accel)"; exit 1; fi; \
	mkdir -p $(dir $(COV_MERGED)) && printf '%s\n' $$runs > $(dir $(COV_MERGED))runs.txt; \
	echo "COV: merging $$(printf '%s\n' $$runs | wc -l) run(s)"; \
	$(IMC) -nocopyright -logfile $(dir $(COV_MERGED))merge.log -execcmd \
	  "merge -runfile $(dir $(COV_MERGED))runs.txt -initial_model union_all -out $(COV_MERGED) -overwrite" \
	  > /dev/null && echo "COV MERGED: $(COV_MERGED)"

cov-accel-report: cov-accel-merge
	@mkdir -p $(COV_REPORT) && rm -f $(COV_REPORT)/summary.txt $(COV_REPORT)/covergroups.txt
	@$(IMC) -nocopyright -logfile $(COV_REPORT)/report.log -execcmd \
	  "load -run $(COV_MERGED); \
	   report -summary -type -metrics overall:block:expression:toggle:fsm:covergroup \
	     -out $(COV_REPORT)/summary.txt; \
	   report -detail -metrics covergroup -all -type -out $(COV_REPORT)/covergroups.txt; \
	   report_metrics -detail -metrics all -out $(COV_REPORT)/html -overwrite" > /dev/null
	@cat $(COV_REPORT)/summary.txt
	@echo "COV REPORT: $(COV_REPORT)/summary.txt, covergroups.txt, html/"

cov-accel-gui:
	$(IMC) -gui -load $(RUN) &

clean:
	rm -rf $(BUILD)
