# Entry point for the whole flow. Runs inside WSL (cademics-cepedi) from the repo root.
# All paths are relative: the absolute path of the repo contains spaces.

SHELL := /bin/bash

PYTHON      ?= python3
VERIBLE_DIR ?= /opt/verible/bin
XRUN        ?= xrun
SEED        ?= 1
TEST        ?= env_smoke_test

BUILD       := build
SCRIPTS     := 05.Verification/common/scripts
SMOKE_DIR   := 05.Verification/env_smoke
SMOKE_BUILD := $(BUILD)/env_smoke

XRUN_FLAGS  := -uvm -access +rwc -timescale 1ns/1ps

# Accelerator UVM: one N x DW configuration per run.
N           ?= 2
DW          ?= 8
SEEDS       ?= 1 2
PLUSARGS    ?=
ACCEL_TESTS := accel_smoke_test accel_directed_test accel_rand_test accel_err_test
ACCEL_DIR   := 05.Verification/unit/accel_uvm
ACCEL_BUILD := $(BUILD)/accel_uvm/n$(N)_w$(DW)
ACCEL_FLAGS := $(XRUN_FLAGS) -F ../../../$(ACCEL_DIR)/accel_uvm.f -top tb_accel_uvm \
               -define ACCEL_N=$(N) -define ACCEL_DW=$(DW)

# Coverage: every run writes to one database, scope = configuration, test = <test>_s<seed>.
# Paths seen from $(ACCEL_BUILD) are three levels down from the repo root.
IMC         ?= imc
COV_WORK    := $(BUILD)/cov_work
COV_MERGED  := $(BUILD)/cov_merged/accel
COV_REPORT  := $(BUILD)/cov_report
COV_FLAGS   := -coverage all -covfile ../../../$(ACCEL_DIR)/accel_cov.ccf \
               -covworkdir ../../cov_work -covscope accel_n$(N)_w$(DW) -covoverwrite

LINT_SRCS := $(shell find 04.RTL $(SMOKE_DIR) -name '*.sv' 2>/dev/null | sort)

.DEFAULT_GOAL := help

.PHONY: help check test lint elab-smoke sim-smoke elab-accel sim-accel regress-accel \
        cov-merge cov-report cov-gui clean

help:
	@echo "Targets (run inside WSL from the repo root):"
	@echo "  check       test + lint + elab-smoke (no license needed)"
	@echo "  test        Python unit tests of 03.Reference (stdlib unittest)"
	@echo "  lint        Verible lint of 04.RTL and the smoke environment"
	@echo "  elab-smoke  elaborate the UVM smoke environment"
	@echo "  sim-smoke   simulate the UVM smoke test (needs license), TEST=$(TEST) SEED=$(SEED)"
	@echo "  elab-accel  elaborate the accelerator UVM environment, N=$(N) DW=$(DW)"
	@echo "  sim-accel   accelerator UVM test with coverage, TEST=<accel_*_test> SEED N DW PLUSARGS"
	@echo "  regress-accel  4 accelerator tests x 9 configurations x SEEDS=\"$(SEEDS)\""
	@echo "  cov-merge   IMC union merge of every run in $(COV_WORK) into $(COV_MERGED)"
	@echo "  cov-report  cov-merge + text summary and HTML report in $(COV_REPORT)/"
	@echo "  cov-gui     open the merged database in the IMC GUI (RUN=<run dir> for a single run)"
	@echo "  clean       remove $(BUILD)/"

check: test lint elab-smoke

test:
	$(PYTHON) -m unittest discover -s 03.Reference -t 03.Reference -p 'test_*.py'

lint:
	@if [ -z "$(LINT_SRCS)" ]; then echo "LINT: no sources"; exit 0; fi
	$(VERIBLE_DIR)/verible-verilog-lint --rules_config=.rules.verible_lint $(LINT_SRCS)
	@echo "LINT OK: $(words $(LINT_SRCS)) file(s)"

# Logs are removed first and the xrun exit code is checked, so a stale log never yields a pass.
elab-smoke:
	@mkdir -p $(SMOKE_BUILD) && rm -f $(SMOKE_BUILD)/elab.log
	rc=0; (cd $(SMOKE_BUILD) && $(XRUN) $(XRUN_FLAGS) -elaborate -F ../../$(SMOKE_DIR)/env_smoke.f \
	  -top tb_env_smoke -l elab.log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/elab_check.sh $(SMOKE_BUILD)/elab.log $$rc

sim-smoke:
	@mkdir -p $(SMOKE_BUILD) && rm -f $(SMOKE_BUILD)/$(TEST)_s$(SEED).log
	rc=0; (cd $(SMOKE_BUILD) && $(XRUN) $(XRUN_FLAGS) -F ../../$(SMOKE_DIR)/env_smoke.f -top tb_env_smoke \
	  +UVM_TESTNAME=$(TEST) -svseed $(SEED) -l $(TEST)_s$(SEED).log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/uvm_verdict.sh $(SMOKE_BUILD)/$(TEST)_s$(SEED).log $$rc

elab-accel:
	@mkdir -p $(ACCEL_BUILD) && rm -f $(ACCEL_BUILD)/elab.log
	rc=0; (cd $(ACCEL_BUILD) && $(XRUN) $(ACCEL_FLAGS) -elaborate -l elab.log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/elab_check.sh $(ACCEL_BUILD)/elab.log $$rc

sim-accel:
	@mkdir -p $(ACCEL_BUILD) && rm -f $(ACCEL_BUILD)/$(TEST)_s$(SEED).log
	rc=0; (cd $(ACCEL_BUILD) && $(XRUN) $(ACCEL_FLAGS) $(COV_FLAGS) \
	  -covtest $(TEST)_s$(SEED) +UVM_TESTNAME=$(TEST) -svseed $(SEED) $(PLUSARGS) \
	  -l $(TEST)_s$(SEED).log > /dev/null) || rc=$$?; \
	bash $(SCRIPTS)/uvm_verdict.sh $(ACCEL_BUILD)/$(TEST)_s$(SEED).log $$rc

regress-accel:
	@fail=0; for n in 2 4 8; do for dw in 8 16 32; do for t in $(ACCEL_TESTS); do \
	  for s in $(SEEDS); do \
	    $(MAKE) --no-print-directory sim-accel N=$$n DW=$$dw TEST=$$t SEED=$$s || fail=$$((fail+1)); \
	  done; done; done; done; \
	echo "REGRESS ACCEL: $$fail falha(s)"; test $$fail -eq 0

# Union merge: the 9 configurations elaborate different models (N x N PEs, DW-sized bins).
cov-merge:
	@runs=$$(find $(COV_WORK) -mindepth 2 -maxdepth 2 -type d 2>/dev/null | sort); \
	if [ -z "$$runs" ]; then echo "COV: no runs in $(COV_WORK) (run sim-accel or regress-accel)"; exit 1; fi; \
	mkdir -p $(dir $(COV_MERGED)) && printf '%s\n' $$runs > $(dir $(COV_MERGED))runs.txt; \
	echo "COV: merging $$(printf '%s\n' $$runs | wc -l) run(s)"; \
	$(IMC) -nocopyright -logfile $(dir $(COV_MERGED))merge.log -execcmd \
	  "merge -runfile $(dir $(COV_MERGED))runs.txt -initial_model union_all -out $(COV_MERGED) -overwrite" \
	  > /dev/null && echo "COV MERGED: $(COV_MERGED)"

cov-report: cov-merge
	@mkdir -p $(COV_REPORT) && rm -f $(COV_REPORT)/summary.txt $(COV_REPORT)/covergroups.txt
	@$(IMC) -nocopyright -logfile $(COV_REPORT)/report.log -execcmd \
	  "load -run $(COV_MERGED); \
	   report -summary -type -metrics overall:block:expression:toggle:fsm:covergroup \
	     -out $(COV_REPORT)/summary.txt; \
	   report -detail -metrics covergroup -all -type -out $(COV_REPORT)/covergroups.txt; \
	   report_metrics -detail -metrics all -out $(COV_REPORT)/html -overwrite" > /dev/null
	@cat $(COV_REPORT)/summary.txt
	@echo "COV REPORT: $(COV_REPORT)/summary.txt, covergroups.txt, html/"

RUN ?= $(COV_MERGED)
cov-gui:
	$(IMC) -gui -load $(RUN) &

clean:
	rm -rf $(BUILD)
