SOC_VERSION ?= v0.1.0
SOC_PACKAGE ?= $(WORKDIR)/leaf-soc-qpe-$(SOC_VERSION).tar.gz
PROGRAM     ?=
RUN_CYCLES  ?= 500000
TECH_DIR    ?= tech

SOC_REPO  = daniel-santos-7/leaf-soc-qpe
RTL_DIR   = rtl
NETLIST   = $(RTL_DIR)/leaf_soc.v
WORKDIR   = work
SIM_DIR   = $(WORKDIR)/vsim
SIM_VVP   = $(SIM_DIR)/leaf_soc_tb.vvp
SIM_HEX   = $(foreach b,0 1 2 3,$(foreach h,lo hi,$(SIM_DIR)/ram1_$(b)_$(h).hex))
TECH_SRAM = $(TECH_DIR)/sram_dp.v

ifneq ($(filter run,$(or $(MAKECMDGOALS),run)),)
ifeq ($(wildcard $(TECH_SRAM)),)
$(error $(TECH_SRAM) is missing)
endif
ifeq ($(PROGRAM),)
$(error run needs PROGRAM=<file>.bin)
endif
endif

.PHONY: run clean

$(RTL_DIR) $(WORKDIR) $(SIM_DIR):
	@mkdir -p $@

FORCE:

$(WORKDIR)/leaf-soc-qpe-$(SOC_VERSION).tar.gz: | $(WORKDIR)
	@gh release download $(SOC_VERSION) -R $(SOC_REPO) -p $(@F) -O $@.tmp --clobber
	@mv $@.tmp $@

# An existing netlist is kept, unless a release or package is given
ifneq ($(filter-out file,$(origin SOC_VERSION) $(origin SOC_PACKAGE)),)
$(NETLIST): FORCE
endif

$(NETLIST): | $(SOC_PACKAGE) $(RTL_DIR)
	@tmp=$$(mktemp -d) && trap 'rm -rf "$$tmp"' EXIT && \
	tar -xzf $(SOC_PACKAGE) -C $$tmp && \
	(cd $$tmp && sha256sum -c --quiet SHA256SUMS) && \
	sh scripts/write_if_changed.sh $@ < $$tmp/$(@F) && \
	echo "$@: $$(grep '^version' $$tmp/MANIFEST), $$(grep '^commit' $$tmp/MANIFEST)"

$(SIM_VVP): $(NETLIST) tbs/leaf_soc_tb.v $(TECH_SRAM) $(TECH_DIR)/ram.v $(wildcard $(TECH_DIR)/*.vh) | $(SIM_DIR)
	@iverilog -g2005 -DUNIT_DELAY -DRAM1_PRELOAD -I $(TECH_DIR) -o $@ $(filter %.v,$^)

$(WORKDIR)/program.bin: $(PROGRAM) scripts/write_if_changed.sh FORCE | $(WORKDIR)
	@sh scripts/write_if_changed.sh $@ < $(PROGRAM)

$(SIM_HEX) &: $(WORKDIR)/program.bin scripts/ram1_hex.py | $(SIM_DIR)
	@python3 scripts/ram1_hex.py $< $(SIM_DIR)

run: $(SIM_VVP) $(SIM_HEX)
	@vvp -n $(SIM_VVP) +cycles=$(RUN_CYCLES)

clean:
	rm -rf $(WORKDIR) $(NETLIST)
