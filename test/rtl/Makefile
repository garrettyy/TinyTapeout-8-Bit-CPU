IVERILOG ?= iverilog
VVP ?= vvp
BUILD_DIR ?= ../sim_build/rtl_checks
SOURCES := $(wildcard ../../src/*.sv)
BENCHES := $(patsubst %.sv,%,$(wildcard *_tb.sv))

.PHONY: test $(BENCHES)
test: $(BENCHES)

$(BENCHES): %: $(BUILD_DIR)/%
	$(VVP) "$<"

$(BUILD_DIR)/%: %.sv $(SOURCES)
	mkdir -p "$(BUILD_DIR)"
	$(IVERILOG) -g2012 -s "$*" -o "$@" $(SOURCES) "$<"
