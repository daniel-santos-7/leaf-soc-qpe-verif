SOC_VERSION ?= v0.1.0
SOC_PACKAGE ?= $(WORKDIR)/leaf-soc-qpe-$(SOC_VERSION).tar.gz
PROGRAM     ?=
RUN_CYCLES  ?= 500000
TECH_DIR    ?= tech
AREA_DEPTH  ?= 3

SOC_REPO  = daniel-santos-7/leaf-soc-qpe
SOC_NAME  = $(notdir $(SOC_PACKAGE:.tar.gz=))
SOC_DIR   = $(WORKDIR)/$(SOC_NAME)
NETLIST   = $(SOC_DIR)/leaf_soc.v
WORKDIR   = work
SIM_DIR   = $(WORKDIR)/vsim
SIM_VVP   = $(SIM_DIR)/leaf_soc_tb.vvp
SIM_HEX   = $(foreach b,0 1 2 3,$(foreach h,lo hi,$(SIM_DIR)/ram1_$(b)_$(h).hex))
AREA_DIR  = $(WORKDIR)/area
TECH_SRAM = $(TECH_DIR)/sram_dp.v

ifneq ($(filter-out clean,$(or $(MAKECMDGOALS),run)),)
ifeq ($(wildcard $(TECH_SRAM)),)
$(error $(TECH_SRAM) is missing)
endif
endif

ifneq ($(filter run,$(or $(MAKECMDGOALS),run)),)
ifeq ($(PROGRAM),)
$(error run needs PROGRAM=<file>.bin)
endif
endif

.PHONY: run area clean

$(WORKDIR) $(SIM_DIR) $(AREA_DIR):
	@mkdir -p $@

FORCE:

$(WORKDIR)/leaf-soc-qpe-$(SOC_VERSION).tar.gz: | $(WORKDIR)
	@gh release download $(SOC_VERSION) -R $(SOC_REPO) -p $(notdir $@) -D $(WORKDIR)

$(SOC_DIR)/SHA256SUMS: $(SOC_PACKAGE) | $(WORKDIR)
	@rm -rf $(SOC_DIR)
	@mkdir -p $(SOC_DIR)
	@tar -xzf $< -C $(SOC_DIR)
	@cd $(SOC_DIR) && sha256sum -c --quiet SHA256SUMS
	@touch $@
	@echo "$(SOC_NAME): $$(grep '^commit' $(SOC_DIR)/MANIFEST)"

$(SIM_VVP): tbs/leaf_soc_tb.v $(SOC_DIR)/SHA256SUMS $(TECH_SRAM) $(TECH_DIR)/ram.v $(wildcard $(TECH_DIR)/*.vh) | $(SIM_DIR)
	@iverilog -g2005 -DUNIT_DELAY -DRAM1_PRELOAD -I $(TECH_DIR) -o $@ $(NETLIST) $(filter %.v,$^)

$(WORKDIR)/program.bin: $(PROGRAM) scripts/write_if_changed.sh FORCE | $(WORKDIR)
	@sh scripts/write_if_changed.sh $@ < $(PROGRAM)

$(SIM_HEX) &: $(WORKDIR)/program.bin scripts/ram1_hex.py | $(SIM_DIR)
	@python3 scripts/ram1_hex.py $< $(SIM_DIR)

run: $(SIM_VVP) $(SIM_HEX)
	@vvp -n $(SIM_VVP) +cycles=$(RUN_CYCLES)

$(AREA_DIR)/area.ys: scripts/write_if_changed.sh FORCE | $(AREA_DIR)
	@printf '%s\n' 'read_verilog $(NETLIST)' 'read_verilog -DSRAM_DP_BLACKBOX $(TECH_SRAM)' \
	    'hierarchy -top leaf_soc' 'synth -top leaf_soc' 'abc -g cmos2' 'opt_clean' 'stat' \
	    | sh scripts/write_if_changed.sh $@

$(AREA_DIR)/area.log: $(AREA_DIR)/area.ys $(SOC_DIR)/SHA256SUMS $(TECH_SRAM)
	@yosys -q -l $@.tmp $< > /dev/null 2>&1 || { tail -20 $@.tmp; exit 1; }
	@mv $@.tmp $@

area: $(AREA_DIR)/area.log scripts/area_report.py
	@echo "$(SOC_NAME) with $(TECH_SRAM), $$(grep '^generics' $(SOC_DIR)/MANIFEST)"
	@python3 scripts/area_report.py $< --depth $(AREA_DEPTH)

clean:
	rm -rf $(WORKDIR)
